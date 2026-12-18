/*==============================================================================
  Projet   : Valorisation des ressources naturelles et coûts de leur dégradation
  Auteure  : Safaa Bkir
  Fichier  : 02_tests.do
  Objet    : 1. Multicolinéarité (VIF)
             2. Stationnarité (Im-Pesaran-Shin)
             3. Cointégration (Pedroni, Kao, Westerlund)
             4. Modèle en niveau : effets fixes / aléatoires, Hausman
             5. Robustesse en niveau (erreurs regroupées par pays)
             6. Diagnostics des erreurs
  Entrée   : data/clean/base_pfe_stata.dta (créée par 01_nettoyage.do)
  Paquets  : ssc install xtserial, xttest3, xtcsd, estout
==============================================================================*/

clear all
set more off
version 17

global root   "C:/Users/SAFAA/OneDrive/Desktop/memoire-ressources-naturelles"
global clean  "$root/data/clean"
global output "$root/output"
global logs   "$root/logs"

capture log close
log using "$logs/02_tests.log", replace text

use "$clean/base_pfe_stata.dta", clear
xtset id_pays annee

local controles_niveau controle_corruption capital_humain services_capital emploi

*------------------------------------------------------------------------------
* 1. Multicolinéarité
*    Seuil d'alerte : VIF > 10
*------------------------------------------------------------------------------
quietly regress ln_pib rentes_c rentes_c2 epuisement `controles_niveau'
estat vif

*------------------------------------------------------------------------------
* 2. Stationnarité – test d'Im, Pesaran et Shin (IPS)
*    H0 : toutes les séries du panel ont une racine unitaire
*    Niveau : avec tendance et un retard ; puis différence première
*------------------------------------------------------------------------------
local series ln_pib rentes_totales epuisement controle_corruption emploi ///
             capital_humain services_capital

foreach v of local series {
    display _newline as result "========== IPS : `v' =========="
    display as text "--- Niveau (tendance, 1 retard)"
    xtunitroot ips `v', trend lags(1)
    display as text "--- Différence première"
    xtunitroot ips D.`v', lags(1)
}

* Capital humain et services du capital ne deviennent stationnaires qu'en
* différence seconde selon IPS : ils sont exclus du test de cointégration
foreach v in capital_humain services_capital {
    display _newline as text "--- `v' : différence seconde"
    xtunitroot ips D2.`v', lags(1)
}

*------------------------------------------------------------------------------
* 3. Cointégration entre les variables I(1)
*    H0 : absence de cointégration
*------------------------------------------------------------------------------
local coint ln_pib rentes_totales epuisement controle_corruption emploi

xtcointtest pedroni    `coint'
xtcointtest kao        `coint'
xtcointtest westerlund `coint'

/* Résultat du mémoire : Pedroni et Kao concluent à la cointégration,
   Westerlund non (p = 0,47). Conclusion favorable mais prudente,
   d'où l'estimation complémentaire en premières différences (03). */

*------------------------------------------------------------------------------
* 4. Modèle en niveau avec effets pays et année
*    ln(PIB) = b1 R + b2 R² + b3 EP + b4 CC + b5 X + mu_i + lambda_t + e
*------------------------------------------------------------------------------
local modele_niveau ln_pib rentes_c rentes_c2 epuisement `controles_niveau' i.annee

xtreg `modele_niveau', fe
estimates store FE
test rentes_c rentes_c2

xtreg `modele_niveau', re
estimates store RE
xttest0                       // Breusch-Pagan : RE contre MCO groupés

hausman FE RE, sigmamore
/* Attention : Stata signale une matrice de différence non définie positive.
   Le Hausman ne suffit donc pas, à lui seul, à trancher entre FE et RE. */

*------------------------------------------------------------------------------
* 5. Robustesse en niveau : erreurs regroupées par pays
*------------------------------------------------------------------------------
xtreg `modele_niveau', fe vce(cluster id_pays)
estimates store FE_cluster
test rentes_c rentes_c2       // non significatif : non-linéarité non robuste

xtreg `modele_niveau', re vce(cluster id_pays)
estimates store RE_cluster

* Tableau comparatif
esttab FE RE FE_cluster RE_cluster using "$output/tab2_niveau.rtf", replace ///
    b(6) p(3) star(* 0.10 ** 0.05 *** 0.01) label                          ///
    drop(*.annee) mtitles("FE" "RE" "FE cluster" "RE cluster")              ///
    stats(N r2_w r2_b r2_o, labels("Observations" "R² within"              ///
          "R² between" "R² overall") fmt(0 4 4 4))                         ///
    title("Tableau 2 – Modèle en niveau (p-values entre parenthèses)")

*------------------------------------------------------------------------------
* 6. Diagnostics des erreurs
*------------------------------------------------------------------------------
* Autocorrélation – test de Wooldridge
xtserial d_ln_pib d_rentes d_rentes2 d_epuisement d_corruption d_emploi

* Hétéroscédasticité de groupe – Wald modifié (après effets fixes)
quietly xtreg d_ln_pib d_rentes d_rentes2 d_epuisement d_corruption d_emploi, fe
xttest3

* Dépendance transversale – Pesaran CD
xtcsd, pesaran abs

/* Conclusion : autocorrélation et hétéroscédasticité présentes ->
   erreurs-types de Driscoll-Kraay dans le modèle final (03_estimations.do) */

log close

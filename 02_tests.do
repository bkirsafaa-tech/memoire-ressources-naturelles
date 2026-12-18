/*==============================================================================
  Projet   : Valorisation des ressources naturelles et coûts de leur dégradation
  Auteure  : Safaa Bkir
  Fichier  : 02_tests.do
  Objet    : Diagnostics et estimations exploratoires (mémoire, sections 3.2.2 à 3.2.8)
             1. Multicolinéarité (VIF)
             2. Dépendance transversale (test CD de Pesaran)
             3. Stationnarité (test CIPS de Pesaran)
             4. Modèle exploratoire en niveau : FE / RE, Hausman, Sargan-Hansen
             5. Diagnostics des résidus du modèle en niveau
             6. Sensibilité de Driscoll-Kraay au nombre de retards (niveau)
             7. Choix FE / RE dans la spécification stationnaire
  Entrée   : data/clean/base_pfe_stata.dta (créée par 01_nettoyage.do)
  Paquets  : ssc install xtcd, xtcips, xtserial, xttest3, xtcsd, xtscc,
             xtoverid, ivreg2, ranktest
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

* Régresseurs du modèle en niveau (population retirée : r = 0,997 avec l'emploi)
local x_niveau nrr NRR2 capital_humain services_capital rentes_minieres     ///
               epuisement emploi renouvelables emissions_co2                ///
               controle_corruption urbanisation

* Régresseurs de la spécification stationnaire finale
local x_final  nrr NRR2 d2_hc services_capital d_minieres epuisement        ///
               d_emploi d_renouvelables d_co2 d_corruption urbanisation

*------------------------------------------------------------------------------
* 1. Multicolinéarité – régression auxiliaire en niveau, sans NRR2
*    Résultat du mémoire : VIF moyen 2,66 ; maximum 5,24 (rentes totales)
*------------------------------------------------------------------------------
quietly regress ln_pib nrr capital_humain services_capital rentes_minieres  ///
                epuisement emploi renouvelables emissions_co2               ///
                controle_corruption urbanisation
estat vif

*------------------------------------------------------------------------------
* 2. Dépendance transversale – test CD de Pesaran (2004)
*    H0 : indépendance entre pays. Rejetée pour toutes les séries sauf
*    le contrôle de la corruption (p = 0,859)
*------------------------------------------------------------------------------
xtcd ln_pib capital_humain services_capital rentes_totales rentes_minieres  ///
     epuisement emploi renouvelables emissions_co2 controle_corruption      ///
     urbanisation

*------------------------------------------------------------------------------
* 3. Stationnarité – CIPS de Pesaran (2007), test de 2e génération
*    retenu comme référence en présence de dépendance transversale
*    H0 : racine unitaire dans toutes les séries du panel
*------------------------------------------------------------------------------
local series ln_pib capital_humain services_capital rentes_totales          ///
             rentes_minieres epuisement emploi renouvelables emissions_co2  ///
             controle_corruption urbanisation

foreach v of local series {
    display _newline as result "========== CIPS : `v' =========="
    xtcips `v', maxlags(1) bglags(1)
    xtcips D.`v', maxlags(1) bglags(1)
}
* Capital humain : stationnaire seulement en différence seconde -> I(2)
xtcips D2.capital_humain, maxlags(1) bglags(1)

/* Ordres retenus : I(0) rentes totales, services du capital, épuisement,
   urbanisation ; I(1) ln_pib, rentes minières, emploi, renouvelables, CO2,
   contrôle de la corruption ; I(2) capital humain.
   Classements conditionnels aux retards et composantes déterministes. */

*------------------------------------------------------------------------------
* 4. Modèle exploratoire en niveau : effets fixes / effets aléatoires
*    Non retenu comme résultat final (variables non stationnaires)
*------------------------------------------------------------------------------
xtreg ln_pib `x_niveau', fe
estimates store FE_niveau

xtreg ln_pib `x_niveau', re
estimates store RE_niveau

hausman FE_niveau RE_niveau, sigmamore      // p = 0,33 : RE non rejeté
quietly xtreg ln_pib `x_niveau', re
xtoverid                                    // p = 0,37 : RE non rejeté

esttab FE_niveau RE_niveau using "$output/tab2_niveau.rtf", replace         ///
    b(6) p(3) star(* 0.10 ** 0.05 *** 0.01) label mtitles("FE" "RE")        ///
    stats(N r2_w, labels("Observations" "R² within") fmt(0 4))              ///
    title("Tableau 2 – Estimations exploratoires en niveau (p-values)")

*------------------------------------------------------------------------------
* 5. Diagnostics des résidus du modèle en niveau
*------------------------------------------------------------------------------
xtserial ln_pib `x_niveau'                  // Wooldridge : autocorrélation

quietly xtreg ln_pib `x_niveau', fe
xttest3                                     // Wald modifié : hétéroscédasticité
xtcsd, pesaran abs                          // Pesaran CD sur résidus FE

*------------------------------------------------------------------------------
* 6. Driscoll-Kraay en niveau : sensibilité au nombre de retards
*    Les coefficients ne changent pas, seule l'inférence varie
*------------------------------------------------------------------------------
xtscc ln_pib `x_niveau', fe                 // retard automatique (29)
xtscc ln_pib `x_niveau', fe lag(3)          // vérification : 3 retards

*------------------------------------------------------------------------------
* 7. Choix FE / RE dans la spécification stationnaire finale
*    Hausman p < 0,001 et Sargan-Hansen p < 0,001 -> effets fixes
*------------------------------------------------------------------------------
quietly xtreg d_ln_pib `x_final', fe
estimates store FE_final
quietly xtreg d_ln_pib `x_final', re
estimates store RE_final
hausman FE_final RE_final, sigmamore

quietly xtreg d_ln_pib `x_final', re
xtoverid

log close

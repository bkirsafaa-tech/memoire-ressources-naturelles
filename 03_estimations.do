/*==============================================================================
  Projet   : Valorisation des ressources naturelles et coûts de leur dégradation
  Auteure  : Safaa Bkir
  Fichier  : 03_estimations.do
  Objet    : Modèle de court terme en premières différences
             - Effets fixes avec erreurs regroupées par pays
             - Estimation finale : effets fixes + Driscoll-Kraay (2 retards)
             - Test de la forme en U inversé et point de retournement
  Modèle   : D.ln(PIB) = a + b1 D.R + b2 (D.R)² + b3 D.EP + b4 D.CC + b5 D.EMP
                         + mu_i + lambda_t + u
  Entrée   : data/clean/base_pfe_stata.dta
  Paquets  : ssc install xtscc, estout
==============================================================================*/

clear all
set more off
version 17

global root   "C:/Users/SAFAA/OneDrive/Desktop/memoire-ressources-naturelles"
global clean  "$root/data/clean"
global output "$root/output"
global logs   "$root/logs"

capture log close
log using "$logs/03_estimations.log", replace text

use "$clean/base_pfe_stata.dta", clear
xtset id_pays annee

local modele d_ln_pib d_rentes d_rentes2 d_epuisement d_corruption d_emploi i.annee

*------------------------------------------------------------------------------
* 1. Effets fixes, erreurs regroupées par pays
*------------------------------------------------------------------------------
xtreg `modele', fe vce(cluster id_pays)
estimates store FE_cluster
test d_rentes d_rentes2          // F(2,29) = 3,16 ; p = 0,057

*------------------------------------------------------------------------------
* 2. Estimation finale : effets fixes + erreurs de Driscoll-Kraay
*    Robustes à l'hétéroscédasticité, à l'autocorrélation et à la
*    dépendance entre pays (Driscoll et Kraay, 1998 ; Hoechle, 2007)
*------------------------------------------------------------------------------
xtscc `modele', fe lag(2)
estimates store DK_FINAL

* Significativité conjointe des deux termes de rentes
test d_rentes d_rentes2          // F(2,28) = 7,55 ; p = 0,0024

*------------------------------------------------------------------------------
* 3. Point de retournement : seuil = -b1 / (2 b2), méthode delta
*------------------------------------------------------------------------------
nlcom (seuil: -_b[d_rentes] / (2*_b[d_rentes2]))
/* Résultat : 15,21 points ; p = 0,091 -> significatif à 10 % seulement.
   Le seuil porte sur la VARIATION annuelle des rentes, pas sur leur niveau. */

* Le seuil se situe-t-il dans l'étendue observée de D.rentes ?
summarize d_rentes

*------------------------------------------------------------------------------
* 4. Robustesse : nombre de retards Driscoll-Kraay
*------------------------------------------------------------------------------
xtscc `modele', fe lag(1)
estimates store DK_lag1

xtscc `modele', fe lag(3)
estimates store DK_lag3

*------------------------------------------------------------------------------
* 5. Tableau des résultats
*------------------------------------------------------------------------------
esttab FE_cluster DK_FINAL DK_lag1 DK_lag3 using "$output/tab3_court_terme.rtf", ///
    replace b(7) se(7) star(* 0.10 ** 0.05 *** 0.01) label                     ///
    keep(d_rentes d_rentes2 d_epuisement d_corruption d_emploi)                 ///
    mtitles("FE cluster" "FE-DK (2)" "FE-DK (1)" "FE-DK (3)")                   ///
    stats(N r2_w, labels("Observations" "R² within") fmt(0 4))                  ///
    title("Tableau 3 – Modèle de court terme en premières différences")        ///
    addnotes("Effets fixes pays et année inclus."                              ///
             "DK : erreurs-types de Driscoll-Kraay (nombre de retards entre parenthèses).")

*------------------------------------------------------------------------------
* 6. Graphique : effet marginal de D.rentes sur la croissance
*------------------------------------------------------------------------------
estimates restore DK_FINAL
local seuil = -_b[d_rentes] / (2*_b[d_rentes2])

twoway function y = _b[d_rentes] + 2*_b[d_rentes2]*x, range(-26 22)         ///
    lcolor(navy) lwidth(medthick)                                             ///
    yline(0, lpattern(dash) lcolor(gs8))                                      ///
    xline(`seuil', lpattern(shortdash) lcolor(maroon))                        ///
    xtitle("Variation annuelle des rentes (points de % du PIB)")              ///
    ytitle("Effet marginal sur la croissance du PIB réel")                    ///
    title("Relation en U inversé à court terme")                              ///
    note("Ligne verticale : point de retournement estimé (≈ 15,2 points)")    ///
    graphregion(color(white))
graph export "$output/fig1_effet_marginal_rentes.png", replace width(1600)

log close

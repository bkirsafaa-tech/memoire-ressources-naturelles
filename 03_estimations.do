/*==============================================================================
  Projet   : Valorisation des ressources naturelles et coûts de leur dégradation
  Auteure  : Safaa Bkir
  Fichier  : 03_estimations.do
  Objet    : Estimation finale du mémoire (sections 3.2.9 et 3.2.10)
             Effets fixes pays + erreurs-types de Driscoll-Kraay (3 retards)
  Modèle   : D.ln(PIB) = a + b1 NRR + b2 NRR² + b3 D2.HC + b4 Capital
                         + b5 D.MIN + b6 EP + b7 D.EMP + b8 D.REN + b9 D.CO2
                         + b10 D.CC + b11 URB + mu_i + v
  Résultat : 840 observations, 30 pays, R² within = 0,1448, F(11,27) = 24,51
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

local x_final nrr NRR2 d2_hc services_capital d_minieres epuisement         ///
              d_emploi d_renouvelables d_co2 d_corruption urbanisation

*------------------------------------------------------------------------------
* 1. Estimation finale : FE + Driscoll-Kraay, 3 retards
*------------------------------------------------------------------------------
xtscc d_ln_pib `x_final', fe lag(3)
estimates store DK3

/* Résultats du mémoire (tableau 30) :
   nrr          0,0082371  p = 0,001   positif et significatif
   NRR2        -0,0000280  p = 0,499   non significatif
   epuisement  -0,0027662  p = 0,030   négatif et significatif
   d_minieres   0,0076374  p = 0,001   positif et significatif
   d_corruption -0,2317243 p = 0,030   signe contraire à l'attendu        */

*------------------------------------------------------------------------------
* 2. Test de non-linéarité
*------------------------------------------------------------------------------
* Le carré des rentes n'est pas significatif : U inversé non confirmé
test NRR2

* Point de retournement mécanique : environ 147 % du PIB, hors du domaine
* observé (0,03 % à 59,14 %) -> aucun seuil interprétable
nlcom (sommet: -_b[nrr] / (2*_b[NRR2]))
summarize nrr

* Pente de la relation à la moyenne et au maximum observé des rentes
quietly summarize nrr
local moy = r(mean)
local max = r(max)
lincom nrr + 2*`moy'*NRR2
lincom nrr + 2*`max'*NRR2

*------------------------------------------------------------------------------
* 3. Sensibilité de l'inférence au nombre de retards
*------------------------------------------------------------------------------
xtscc d_ln_pib `x_final', fe lag(2)
estimates store DK2
xtscc d_ln_pib `x_final', fe lag(4)
estimates store DK4

*------------------------------------------------------------------------------
* 4. Tableau des résultats
*------------------------------------------------------------------------------
esttab DK3 DK2 DK4 using "$output/tab3_estimation_finale.rtf", replace      ///
    b(7) se(7) star(* 0.10 ** 0.05 *** 0.01) label                          ///
    mtitles("FE-DK (3)" "FE-DK (2)" "FE-DK (4)")                             ///
    stats(N r2_w, labels("Observations" "R² within") fmt(0 4))               ///
    title("Tableau 3 – Estimation finale : variable dépendante D.ln(PIB)")  ///
    addnotes("Effets fixes pays. Erreurs-types de Driscoll-Kraay"           ///
             "(nombre de retards entre parenthèses).")

*------------------------------------------------------------------------------
* 5. Graphique : pente estimée selon le niveau des rentes
*------------------------------------------------------------------------------
estimates restore DK3
twoway function y = _b[nrr] + 2*_b[NRR2]*x, range(0 60)                     ///
    lcolor(navy) lwidth(medthick) yline(0, lpattern(dash) lcolor(gs8))      ///
    xtitle("Rentes totales des ressources naturelles (% du PIB)")           ///
    ytitle("Pente estimée sur la croissance")                               ///
    title("Pente de la relation rentes–croissance")                          ///
    note("La pente reste positive sur le domaine observé ; NRR² non significatif.") ///
    graphregion(color(white))
graph export "$output/fig1_pente_rentes.png", replace width(1600)

log close

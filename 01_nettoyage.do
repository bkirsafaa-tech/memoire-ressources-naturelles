/*==============================================================================
  Projet   : Valorisation des ressources naturelles et coûts de leur dégradation :
             existence d'effets non linéaires sur la performance économique
  Auteure  : Safaa Bkir – Master de recherche, FSJES Agdal, Université Mohammed V
  Fichier  : 01_nettoyage.do
  Objet    : Préparer le panel (30 pays, 1990-2019, 900 observations)
             et construire les variables du modèle
  Entrée   : data/raw/base_brute.dta
  Sortie   : data/clean/base_pfe_stata.dta
  Logiciel : Stata 17 ou plus récent
==============================================================================*/

clear all
set more off
version 17

*------------------------------------------------------------------------------
* 0. Chemins (modifier uniquement la ligne ci-dessous)
*------------------------------------------------------------------------------
global root "C:/Users/SAFAA/OneDrive/Desktop/memoire-ressources-naturelles"

global raw    "$root/data/raw"
global clean  "$root/data/clean"
global output "$root/output"
global logs   "$root/logs"

capture mkdir "$clean"
capture mkdir "$output"
capture mkdir "$logs"

capture log close
log using "$logs/01_nettoyage.log", replace text

*------------------------------------------------------------------------------
* 1. Import de la base brute et noms de variables courts
*    Sources : Penn World Table 10.01, Banque mondiale (WDI), V-Dem
*------------------------------------------------------------------------------
use "$raw/base_brute.dta", clear

* La base brute contient 15 variables, renommées dans l'ordre
assert c(k) == 15
rename (*) (code_pays pays annee pib_reel capital_humain emploi population   ///
            services_capital rentes_totales rentes_minieres epuisement        ///
            renouvelables emissions_co2 controle_corruption urbanisation)

label variable pib_reel            "PIB réel, optique production (M$ PPA 2017)"
label variable capital_humain      "Indice de capital humain"
label variable emploi              "Emploi (millions)"
label variable population          "Population (millions)"
label variable services_capital    "Services du capital (2017 = 1)"
label variable rentes_totales      "Rentes totales des ressources naturelles (% PIB)"
label variable rentes_minieres     "Rentes minières (% PIB)"
label variable epuisement          "Épuisement des ressources naturelles (% RNB)"
label variable renouvelables       "Énergies renouvelables (% conso. finale)"
label variable emissions_co2       "Émissions de CO2 par habitant (t éq. CO2)"
label variable controle_corruption "Contrôle de la corruption (1 - indice V-Dem)"
label variable urbanisation        "Population urbaine (%)"

*------------------------------------------------------------------------------
* 2. Structure du panel et contrôles de qualité
*------------------------------------------------------------------------------
encode code_pays, generate(id_pays)
xtset id_pays annee

* Doublons pays-année : aucun attendu
duplicates report id_pays annee

* Panel fortement équilibré : 30 pays x 30 ans = 900 observations
xtdescribe
count
assert r(N) == 900

* Aucune valeur manquante sur les variables numériques
misstable summarize pib_reel-urbanisation

*------------------------------------------------------------------------------
* 3. Variables du modèle en niveau
*------------------------------------------------------------------------------
* Performance économique : logarithme du PIB réel
generate ln_pib = ln(pib_reel)
label variable ln_pib "Log du PIB réel"

* Terme quadratique brut des rentes
generate rentes_totales2 = rentes_totales^2
label variable rentes_totales2 "Rentes totales au carré"

* Rentes centrées sur leur moyenne : réduit la colinéarité entre le terme
* linéaire et le terme quadratique (corrélation 0,95 -> 0,84)
quietly summarize rentes_totales
generate rentes_c  = rentes_totales - r(mean)
generate rentes_c2 = rentes_c^2
label variable rentes_c  "Rentes centrées"
label variable rentes_c2 "Rentes centrées au carré"

*------------------------------------------------------------------------------
* 4. Variables du modèle de court terme (premières différences)
*    Perte de la première année : 870 observations
*------------------------------------------------------------------------------
generate d_ln_pib     = D.ln_pib
generate d_rentes     = D.rentes_totales
generate d_rentes2    = d_rentes^2
generate d_epuisement = D.epuisement
generate d_corruption = D.controle_corruption
generate d_emploi     = D.emploi

label variable d_ln_pib     "Variation du log du PIB réel (≈ croissance)"
label variable d_rentes     "Variation des rentes naturelles"
label variable d_rentes2    "Variation des rentes au carré"
label variable d_epuisement "Variation de l'épuisement des ressources"
label variable d_corruption "Variation du contrôle de la corruption"
label variable d_emploi     "Variation de l'emploi"

*------------------------------------------------------------------------------
* 5. Statistiques descriptives et corrélations
*------------------------------------------------------------------------------
summarize pib_reel rentes_totales rentes_minieres epuisement               ///
          controle_corruption capital_humain services_capital emploi       ///
          population renouvelables emissions_co2 urbanisation

* Export du tableau descriptif (nécessite : ssc install estout)
estpost summarize pib_reel rentes_totales rentes_minieres epuisement       ///
                  controle_corruption capital_humain services_capital      ///
                  emploi population renouvelables emissions_co2 urbanisation
esttab using "$output/tab1_descriptives.rtf", replace                     ///
    cells("count mean(fmt(3)) sd(fmt(3)) min(fmt(3)) max(fmt(3))")         ///
    label nonumber noobs title("Tableau 1 – Statistiques descriptives")

* Corrélations principales
pwcorr ln_pib rentes_totales epuisement controle_corruption               ///
       capital_humain emploi population, sig

* Effet du centrage sur la colinéarité du terme quadratique
pwcorr rentes_totales rentes_totales2
pwcorr rentes_c rentes_c2

* Emploi et population sont quasi colinéaires (r = 0,997) :
* ils ne sont jamais introduits ensemble dans un même modèle
pwcorr emploi population

*------------------------------------------------------------------------------
* 6. Sauvegarde
*------------------------------------------------------------------------------
compress
save "$clean/base_pfe_stata.dta", replace

log close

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
* 3. Variables en niveau
*------------------------------------------------------------------------------
* Performance économique : logarithme du PIB réel
generate ln_pib = ln(pib_reel)
label variable ln_pib "Log du PIB réel"

* Rentes totales (NRR) et terme quadratique pour tester la non-linéarité
generate nrr  = rentes_totales
generate NRR2 = nrr^2
label variable nrr  "Rentes totales des ressources naturelles (% PIB)"
label variable NRR2 "Rentes totales au carré"

*------------------------------------------------------------------------------
* 4. Transformations retenues après le test CIPS (voir 02_tests.do)
*    I(0) : nrr, NRR2, services du capital, épuisement, urbanisation -> niveau
*    I(1) : ln_pib, rentes minières, emploi, renouvelables, CO2,
*           contrôle de la corruption                              -> D.
*    I(2) : capital humain                                         -> D2.
*    La seconde différence fait perdre 2 ans par pays : 840 observations
*------------------------------------------------------------------------------
generate d_ln_pib        = D.ln_pib
generate d2_hc           = D2.capital_humain
generate d_minieres      = D.rentes_minieres
generate d_emploi        = D.emploi
generate d_renouvelables = D.renouvelables
generate d_co2           = D.emissions_co2
generate d_corruption    = D.controle_corruption

label variable d_ln_pib        "Variation du log du PIB réel (≈ croissance)"
label variable d2_hc           "Seconde différence du capital humain"
label variable d_minieres      "Variation des rentes minières"
label variable d_emploi        "Variation de l'emploi"
label variable d_renouvelables "Variation des énergies renouvelables"
label variable d_co2           "Variation des émissions de CO2 par habitant"
label variable d_corruption    "Variation du contrôle de la corruption"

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
pwcorr ln_pib rentes_totales epuisement capital_humain emploi             ///
       controle_corruption, sig

* Corrélations à surveiller : rentes-épuisement (0,77), capital humain-corruption (0,74)
pwcorr rentes_totales epuisement capital_humain controle_corruption

* Emploi et population sont quasi colinéaires (r = 0,997) :
* la population est retirée de toutes les spécifications
pwcorr emploi population

*------------------------------------------------------------------------------
* 6. Sauvegarde
*------------------------------------------------------------------------------
compress
save "$clean/base_pfe_stata.dta", replace

log close

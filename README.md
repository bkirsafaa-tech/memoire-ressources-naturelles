# Rentes des ressources naturelles, épuisement et croissance

Code Stata de mon mémoire de master de recherche en **sciences économiques de l'environnement** (FSJES Agdal, Université Mohammed V de Rabat, 2025–2026).

> **Titre :** « Valorisation des ressources naturelles et coûts de leur dégradation : existence d'effets non linéaires sur la performance économique »
> Directeur : Pr. Mohammed Bijou. Soutenu le 30/09/2026, noté 16/20.

## Question de recherche

Dans quelle mesure les rentes des ressources naturelles sont-elles associées à la performance économique, et cette relation est-elle non linéaire lorsque l'on tient compte de l'épuisement du capital naturel et de la qualité institutionnelle ?

## Données

Panel fortement équilibré de **30 pays observés de 1990 à 2019** (900 observations en niveau).

| Variable | Source |
|---|---|
| PIB réel (optique production), capital humain, services du capital, emploi | Penn World Table 10.01 |
| Rentes totales et minières des ressources naturelles (% du PIB) | Banque mondiale, WDI |
| Épuisement des ressources naturelles (% du RNB) | Banque mondiale, WDI |
| Énergies renouvelables, émissions de CO₂ par habitant, urbanisation | Banque mondiale, WDI |
| Contrôle de la corruption (1 − indice de corruption politique, échelle 0–1) | V-Dem |

**Pays :** Afrique du Sud, Angola, Arabie saoudite, Australie, Botswana, Brésil, Canada, Chili, Chine, Colombie, Équateur, États-Unis, Fidji, France, Gabon, Indonésie, Jordanie, Koweït, Malaisie, Maroc, Mexique, Mongolie, Nigeria, Norvège, Pérou, Qatar, Trinité-et-Tobago, Tunisie, Turquie, Zambie.

La base brute est fournie dans `data/raw/base_brute.dta`.

## Méthode

1. **Diagnostics** : corrélations et VIF (retrait de la population, quasi colinéaire avec l'emploi), dépendance transversale (test CD de Pesaran), stationnarité (**CIPS de Pesaran**, test de deuxième génération).
2. **Estimations exploratoires en niveau** : effets fixes et aléatoires, tests de Hausman et de Sargan-Hansen, diagnostics des résidus, sensibilité de Driscoll-Kraay au nombre de retards.
3. **Spécification stationnaire finale** : variable dépendante = variation du log du PIB réel ; variables I(0) en niveau, I(1) en différence première, capital humain I(2) en différence seconde (840 observations).
4. **Estimation finale** : effets fixes pays avec erreurs-types de **Driscoll-Kraay (3 retards)**, robustes à l'hétéroscédasticité, à l'autocorrélation et à la dépendance entre pays.
5. **Non-linéarité** : terme quadratique des rentes (NRR²) et point de retournement.

## Résultats principaux

| Variable | Coefficient | p-value |
|---|---|---|
| Rentes totales (NRR) | 0,0082 | 0,001 |
| NRR² | −0,00003 | 0,499 |
| Épuisement des ressources | −0,0028 | 0,030 |
| Δ Rentes minières | 0,0076 | 0,001 |
| Δ Contrôle de la corruption | −0,2317 | 0,030 |

*Variable dépendante : Δln(PIB). 840 observations, 30 pays, R² within = 0,145, F(11,27) = 24,51. Autres contrôles : Δ²capital humain, services du capital, Δemploi, Δrenouvelables, ΔCO₂, urbanisation.*

- Les **rentes** sont associées **positivement** à la croissance de court terme.
- L'**épuisement** des ressources est associé **négativement** à la croissance : un point de % du RNB en plus correspond à environ 0,28 point de croissance en moins.
- Le terme quadratique n'est **pas significatif** : la relation en **U inversé n'est pas confirmée**, et le point de retournement mécanique (≈ 147 % du PIB) se situe hors du domaine observé.
- Le signe négatif du contrôle de la corruption est contraire à l'attendu et appelle des vérifications.

**Limites** : endogénéité possible, absence d'effets temporels explicites, classement I(2) du capital humain à vérifier. Les résultats sont des associations conditionnelles, pas des effets causaux.

## Organisation du dépôt

```
memoire-ressources-naturelles/
├── 01_nettoyage.do      Préparation du panel et transformations des variables
├── 02_tests.do          VIF, CD de Pesaran, CIPS, modèle en niveau, diagnostics, choix FE/RE
├── 03_estimations.do    Estimation finale FE-Driscoll-Kraay, non-linéarité, graphique
├── data/
│   ├── raw/             Base brute (base_brute.dta)
│   └── clean/           Base préparée (créée par 01_nettoyage.do)
├── output/              Tableaux (.rtf) et graphique (.png)
└── logs/                Journaux d'exécution
```

## Reproduire les résultats

1. Installer les paquets Stata nécessaires :
   ```stata
   ssc install estout
   ssc install xtscc
   ssc install xtcd
   ssc install xtcips
   ssc install xtserial
   ssc install xttest3
   ssc install xtcsd
   ssc install xtoverid
   ssc install ivreg2
   ssc install ranktest
   ```
2. Modifier le chemin `global root` en haut de chaque do-file.
3. Exécuter les fichiers dans l'ordre : `01` → `02` → `03`.

Stata 17 ou plus récent.

## Contact

**Safaa Bkir**, économiste junior en environnement
[LinkedIn](https://linkedin.com/in/safaa-bkir) · bkirsafaa@gmail.com

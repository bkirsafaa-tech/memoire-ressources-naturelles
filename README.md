# Ressources naturelles, dégradation et croissance : une relation non linéaire ?

Code Stata de mon mémoire de master de recherche en **sciences économiques de l'environnement** (FSJES Agdal, Université Mohammed V de Rabat, 2026).

> **Titre :** « Valorisation des ressources naturelles et coûts de leur dégradation : existence d'effets non linéaires sur la performance économique »
> Directeur : Pr. Mohammed Bijou. Soutenu le 30/09/2026, noté 16/20.

## Question de recherche

Les rentes tirées des ressources naturelles soutiennent-elles la croissance économique de façon linéaire, ou leur effet s'inverse-t-il au-delà d'un certain seuil ? Quel est le rôle de l'épuisement des ressources ?

## Données

Panel fortement équilibré de **30 pays observés de 1990 à 2019**, soit 900 observations en niveau et 870 en premières différences.

| Variable | Source |
|---|---|
| PIB réel (optique production), emploi, population, capital humain, services du capital | Penn World Table 10.01 |
| Rentes totales et minières des ressources naturelles (% du PIB) | Banque mondiale, WDI |
| Épuisement des ressources naturelles (% du RNB) | Banque mondiale, WDI |
| Énergies renouvelables, émissions de CO₂ par habitant, urbanisation | Banque mondiale, WDI |
| Contrôle de la corruption (1 − indice de corruption politique) | V-Dem |

**Pays :** Afrique du Sud, Angola, Arabie saoudite, Australie, Botswana, Brésil, Canada, Chili, Chine, Colombie, Équateur, États-Unis, Fidji, France, Gabon, Indonésie, Jordanie, Koweït, Malaisie, Maroc, Mexique, Mongolie, Nigeria, Norvège, Pérou, Qatar, Trinité-et-Tobago, Tunisie, Turquie, Zambie.

La base brute est fournie dans `data/raw/base_brute.dta`.

## Méthode

1. **Préparation** : logarithme du PIB réel, rentes centrées sur leur moyenne (pour limiter la colinéarité avec le terme quadratique), variables en premières différences.
2. **Tests préalables** : VIF, racine unitaire d'Im-Pesaran-Shin, cointégration de Pedroni, Kao et Westerlund.
3. **Modèle en niveau** : effets fixes et aléatoires avec effets année, test de Hausman, erreurs regroupées par pays.
4. **Diagnostics** : autocorrélation (Wooldridge), hétéroscédasticité (Wald modifié), dépendance transversale (Pesaran CD).
5. **Modèle final de court terme** : effets fixes pays et année en premières différences, avec erreurs-types de **Driscoll-Kraay** (2 retards).
6. **Non-linéarité** : test conjoint des termes linéaire et quadratique, point de retournement calculé par la méthode delta.

## Résultats principaux

| Variable | Coefficient | p-value |
|---|---|---|
| Δ Rentes | 0,0066 | 0,009 |
| (Δ Rentes)² | −0,0002 | 0,027 |
| Δ Épuisement | 0,0001 | 0,947 |
| Δ Contrôle de la corruption | −0,2840 | 0,009 |
| Δ Emploi | −0,0001 | 0,957 |

*870 observations, 30 pays, R² within = 0,373. Test conjoint des rentes : F(2,28) = 7,55 ; p = 0,0024.*

- **Relation en U inversé à court terme** : une hausse des rentes est d'abord associée à une croissance plus forte, mais cet effet s'atténue puis s'inverse.
- **Point de retournement** estimé à **15,2 points** de variation annuelle des rentes. Il n'est significatif qu'au seuil de 10 % (p = 0,091) et doit être lu comme un ordre de grandeur.
- En niveau, la non-linéarité n'est pas robuste au regroupement des erreurs par pays. L'épuisement des ressources a un effet négatif en niveau, mais non significatif à court terme.

**Limites** : les tests de cointégration ne concordent pas tous (Westerlund), l'endogénéité n'est pas traitée, et les résultats sont des associations conditionnelles, pas des effets causaux.

## Organisation du dépôt

```
memoire-ressources-naturelles/
├── 01_nettoyage.do      Préparation du panel et construction des variables
├── 02_tests.do          VIF, stationnarité, cointégration, modèle en niveau, diagnostics
├── 03_estimations.do    Modèle final Driscoll-Kraay, point de retournement, graphique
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
   ssc install xtserial
   ssc install xttest3
   ssc install xtcsd
   ```
2. Modifier le chemin `global root` en haut de chaque do-file.
3. Exécuter les fichiers dans l'ordre : `01` → `02` → `03`.

Stata 17 ou plus récent.

## Contact

**Safaa Bkir**, économiste junior en environnement
[LinkedIn](https://linkedin.com/in/safaa-bkir) · bkirsafaa@gmail.com

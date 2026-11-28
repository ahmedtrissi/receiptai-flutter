# projet-groupe-8 : ReceiptAI (Flutter)

## Objectif du  projet
ReceiptAI est une application mobile cross-platform (iOS & Android) permettant aux
étudiants et jeunes actifs à budget limité de suivre automatiquement leurs dépenses
en photographiant leurs tickets de caisse papier. L'intelligence artificielle 
 analyse l'image du ticket, en extrait les informations clés (montant,
date, enseigne, catégorie) et les enregistre dans un tableau de bord de suivi
budgétaire clair et intuitif.


## Membres de l'équipe

| Nom | Rôle Scrum | Responsabilité |
|---|---|---|
| El Mehdi Griguaa | Product Owner + Dev Backend | Laravel API, OpenAI Vision, MySQL |
| Mohammed Aich | Scrum Master + Dev Mobile | Flutter UI — dashboard, historique |
| Ahmed Trissi | Développeur Mobile | Flutter UI — scanner, budget, auth |
| Moussa Omar Meraneh | QA + Documentation | Tests PHPUnit, JIRA, documentation |

## Liste des fonctionnalités principales
- 📸 **Scanner IA** — Photographier un ticket → extraction automatique via GPT-4o Vision
- ✏️ **Saisie manuelle** — Enregistrer une dépense sans ticket (marché, taxi, etc.)
- 📊 **Tableau de bord** — Graphiques de dépenses par catégorie, semaine, mois
- 💰 **Gestion du budget** — Définir des plafonds par catégorie avec alertes push
- 🕓 **Historique** — Liste paginée de tous les tickets avec filtres
- 🤖 **Assistant IA** — Questions en langage naturel sur ses dépenses
- 🔐 **Authentification** — Inscription, connexion, vérification email, JWT

## Stack technique
- **Backend :** Laravel 11 (PHP) + MySQL 8
- **Frontend :** Flutter (Dart)
- **IA :** GROQ API 
- **Auth :** Laravel Sanctum
- **Notifications :** Firebase Cloud Messaging
- **Méthodologie :** Agile / Scrum — 4 sprints de 2 semaines

## Encadrant
Pr. Hiba Asri — Module Gestion de Projet 2025–2026

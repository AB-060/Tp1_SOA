# TP1 — SOAP et WSDL

TP1 du module Architecture SOA & Web Services (SupNum, Licence Informatique, 2026-2027).

## Structure

- `emprunt-codefirst/` — Partie A : service SOAP développé en code-first (JAX-WS génère le WSDL depuis les annotations Java)
- `emprunt-contractfirst/` — Partie B : service SOAP développé en contract-first (le WSDL est écrit à la main, `wsimport` génère les classes Java)
- `reponses.md` — Réponses aux questions du TP

## Lancer un service

```bash
cd emprunt-codefirst   # ou emprunt-contractfirst
./run.sh
```

Le WSDL est alors disponible sur `http://localhost:8080/bib/EmpruntService?wsdl`.

## Prérequis

- JDK 17+ (testé avec JDK 21/25 en ciblant le langage 17)
- Maven 3.9+

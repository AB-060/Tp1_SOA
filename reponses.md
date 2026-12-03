# TP1 — SOAP et WSDL — Réponses

## Partie A — Code-first

### Étape 1

1. L'annotation `@WebService` fait de `EmpruntService` un service web. L'annotation `@WebFault(name = "LivreIndisponible", targetNamespace = "http://supnum.mr/bib")` fait de `LivreIndisponibleException` une erreur déclarée dans le contrat.

2. Les classes de données doivent avoir un constructeur vide car JAX-WS (via JAXB) les sérialise/désérialise par réflexion : il instancie l'objet avec le constructeur sans argument, puis remplit les champs un par un. Sans constructeur vide, la désérialisation échoue.

### Étape 2

1. URL du service : `http://localhost:8080/bib/EmpruntService`. Opérations : `emprunterLivre` (messages `emprunterLivre` / `emprunterLivreResponse`, avec un fault `LivreIndisponibleException`) et `rendreLivre` (messages `rendreLivre` / `rendreLivreResponse`).

2. Style `document`, use `literal`. Le binding utilise le namespace `http://schemas.xmlsoap.org/wsdl/soap/`, donc c'est du **SOAP 1.1** (le SOAP 1.2 utiliserait `.../wsdl/soap12/`).

3. Dans le XSD généré en code-first, `isbn` est un simple `xs:string` et `dateRetour` est aussi un `xs:string`. La règle de format de l'ISBN (le motif `97[89]-...`) n'apparaît **pas** : JAX-WS génère le schéma depuis les types Java (`String`), qui ne portent aucune contrainte métier.

4. Dans SoapUI, les paramètres `idAdherent` et `isbn` n'ont pas de préfixe de namespace (le schéma n'impose pas `elementFormDefault="qualified"` pour ces enfants dans la version générée).

5. Dans l'onglet Raw de SoapUI : HTTP est la couche de transport (POST, en-têtes `Content-Type`, `SOAPAction`), XML est le format de sérialisation des données, SOAP est l'enveloppe qui structure le message (Header/Body) au-dessus du XML. Le WSDL, lui, n'apparaît pas dans l'échange : c'est le contrat lu *avant* l'appel, qui décrit ce que l'échange doit contenir.

### Étape 3

1. POST est utilisé même pour lire une information car SOAP transporte sa propre sémantique d'opération dans le corps du message (l'élément `emprunterLivre`) ; HTTP n'est qu'un simple transport, SOAP n'utilise pas les verbes HTTP de façon sémantique comme REST.

2. Le bloc `jeton` du Header n'a pas empêché le traitement par défaut : sans `mustUnderstand`, un header inconnu est simplement ignoré par le serveur.

3. Le service répond `415 Unsupported Media Type` au message SOAP 1.2, car le binding du WSDL ne déclare que du SOAP 1.1 (`http://schemas.xmlsoap.org/wsdl/soap/`) ; l'endpoint n'accepte pas le `Content-Type: application/soap+xml` propre à SOAP 1.2.

4. Les cinq erreurs du message à corriger :
   - `<soap:envelope>` en minuscule au lieu de `<soap:Envelope>` (XML est sensible à la casse)
   - Namespace `http://supnum.mr/bibliotheque` au lieu de `http://supnum.mr/bib`
   - Balise fermante `</rendreLivre>` sans préfixe `bib:`, ne correspondant pas à l'ouvrante `<bib:rendreLivre>`
   - L'élément paramètre utilisé est `<bib:numero>` alors que le schéma attend `<numeroEmprunt>`
   - `<soap:Header>` placé après `<soap:Body>` au lieu d'avant (ordre invalide selon le schéma SOAP)

   Certaines de ces erreurs cassent le parsing XML avant même d'atteindre le niveau SOAP (balise mal fermée), provoquant une coupure de connexion sans réponse exploitable plutôt qu'une Fault SOAP propre.

### Étape 4

1. Cas 1 (ISBN mal formé) : `faultcode = S:Client`, `faultstring = "ISBN mal formé : 978-2-10"`, code HTTP `500`.
   Cas 2 (livre déjà emprunté) : `faultcode = S:Server`, `faultstring = "Livre indisponible"`, code HTTP `500`.

2. Dans le cas 2, `<detail>` contient l'élément `LivreIndisponible` avec `isbn` et `retourPrevu`. Sa structure est décrite dans le WSDL par le message de fault `LivreIndisponibleException`, dont la part référence l'élément `LivreIndisponible` du schéma.

3. JAX-WS a choisi `S:Server` pour le livre indisponible (car c'est une exception Java applicative, pas une erreur de requête détectée explicitement comme `Client` dans le code). On aurait pu argumenter pour `Client`, puisque c'est en réalité une situation métier prévisible côté appelant (demander un livre qui est déjà sorti), pas une panne serveur.

4. Avec `mustUnderstand="1")`, le serveur renvoie une Fault `S:MustUnderstand` car il ne reconnaît/ne traite pas ce header obligatoire. Avec `"0"` (ou sans l'attribut), le header est ignoré silencieusement et la requête est traitée normalement.

5. La Fault SOAP 1.2 écrite à la main utilise une structure différente : `<soap:Code>/<soap:Value>` au lieu de `<faultcode>`, `<soap:Reason>/<soap:Text xml:lang="...">` au lieu de `<faultstring>` (avec obligation de préciser la langue), et `<soap:Detail>` au lieu de `<detail>`. Le nom de l'élément racine reste `<soap:Fault>` dans les deux versions mais le contenu interne diffère structurellement entre SOAP 1.1 et 1.2.

## Partie B — Contract-first

### Étape 5

1. Opération : `emprunterLivre`. Message de fault : `LivreIndisponibleFault` (référence à l'élément `LivreIndisponible`). Action SOAP à envoyer : `http://supnum.mr/bib/emprunterLivre`.

2. Signature générée dans `EmpruntPortType` :
```java
EmpruntType emprunterLivre(String idAdherent, String isbn) throws LivreIndisponibleFault
```

3. Le type Java généré pour `dateRetour` est `XMLGregorianCalendar` (car le XSD déclare `xs:date`). En partie A, c'était une simple `String` (puisque le XSD généré automatiquement n'utilisait que `xs:string`).

4. Le nom de la classe d'exception générée est `LivreIndisponibleFault`. Ce nom vient du `name="LivreIndisponible"` donné au `wsdl:fault` dans la définition de l'opération (wsimport ajoute le suffixe `Fault`).

### Étape 6

1. Le WSDL publié avec `wsdlLocation` est exactement celui fourni : il contient bien le motif de l'ISBN (`pattern value="97[89]-\d-\d{2,5}-\d{2,6}-\d"`) et le type `xs:date` pour les dates.

2. Oui, il a fallu modifier `01-emprunter.xml` : le schéma de la partie B utilise `elementFormDefault="qualified"`, donc les éléments enfants (`idAdherent`, `isbn`) doivent être préfixés avec le namespace `bib:`. Sans cela, JAXB ne les reconnaît pas et les valeurs restent `null` côté serveur (observé avec l'erreur `Cannot invoke "String.equals(Object)" because "isbn" is null`).

3. Sans `@SchemaValidation`, l'ISBN `978-2-10` est accepté par le serveur sans contrôle de format (seule la comparaison métier avec `978-2-10-074444-4` est faite dans le code) — c'est un bug silencieux. Avec `@SchemaValidation`, l'ISBN `978-2-10` est rejeté avant même d'atteindre le code métier, avec une Fault `S:Client` et un message `cvc-pattern-valid` citant explicitement le motif XSD violé.

4. En retirant `wsdlLocation`, le WSDL publié change radicalement : JAX-WS régénère un contrat depuis les annotations et classes Java compilées (comme en code-first), au lieu de republier le fichier `.wsdl` d'origine. Le schéma n'est plus inclus inline (référencé via un `?xsd=1` séparé et probablement appauvri), le binding est renommé `EmpruntPortBinding`, et le fault est renommé `LivreIndisponibleFault` au lieu de `LivreIndisponible`. Le contrat exposé n'est alors plus fidèle au document source.

## Conclusion

1. Deux différences observées entre le WSDL de la partie A et celui de la partie B :
   - Le schéma de la partie B contient le motif de validation de l'ISBN et utilise `xs:date` pour les dates, alors que la partie A génère de simples `xs:string` sans contrainte.
   - Les noms des éléments (bindings, faults) sont ceux choisis manuellement dans le WSDL écrit à la main (partie B), alors qu'en partie A ils sont dérivés automatiquement des noms de classes/méthodes Java.

2. Si on renomme `dateRetour` dans le code (partie A, code-first), le projet **emprunt-codefirst** voit son contrat changer automatiquement, car le WSDL est régénéré à chaque démarrage à partir des annotations Java. Risque pour les clients : tout client ayant généré son code à partir de l'ancien WSDL (avec `dateRetour`) cessera de fonctionner silencieusement ou en erreur, car le nouveau WSDL expose un nom de champ différent — rupture de contrat non maîtrisée.

3. Pour le service Paiement partagé entre Scolarité (.NET), Bibliothèque (PHP) et le portail (Node.js) : **contract-first**, car plusieurs équipes et langages différents doivent s'accorder sur un contrat stable et indépendant de l'implémentation ; le WSDL sert de référence commune figée.
   Pour un prototype interne de deux jours : **code-first**, car il n'y a qu'un seul consommateur (ou aucun externe), et la rapidité de développement prime sur la stabilité du contrat.

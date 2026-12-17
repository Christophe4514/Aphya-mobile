# Aphya-mobile
Application mobile aphya project

## Connexion au serveur APHYA

L'application lit ses données sur l'API mobile du site (`/api/mobile/`).
Par défaut elle vise `http://10.0.2.2:8000` sur l'émulateur Android et
`http://localhost:8000` ailleurs. Pour un autre serveur :

```bash
cd aphya
flutter run --dart-define=API_BASE_URL=https://votre-serveur.example
```

Les tests utilisent un faux serveur : `flutter test`.

## Sécurité

- En version publiée (`flutter build --release`), l'application refuse toute adresse
  en `http://` : seule une adresse `https://` est acceptée. Seule exception :
  `localhost`, qui ne passe pas par le réseau.
- Les jetons de connexion sont gardés dans le stockage sécurisé du téléphone
  (Keychain sur iOS, Keystore sur Android), jamais en clair.
- Le jeton d'accès dure 15 minutes. Il est renouvelé automatiquement et
  révoqué à la déconnexion ou au changement de mot de passe.
- La connexion suit les règles du site : nombre d'essais limité, vérification
  de l'e-mail, code de double authentification, comptes pros validés seulement.

## Écrans

- Patient : accueil, Aphya Core (dossier modifiable), AphyaPharma (réservation,
  paiement au retrait), Aphya Find, Aphya Bot, commandes, suivi des règles,
  messagerie, inscription.
- Médecin : ordonnances (rédaction, annulation), patients et leur dossier, messages.
- Pharmacie : commandes (encaissement, remise, annulation), caisse, ordonnance par
  code, stock et lots.
- Urgences : profil du service et disponibilité.
- Médecin ou pharmacie pas encore validé : dossier d'agrément et clé d'activation.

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

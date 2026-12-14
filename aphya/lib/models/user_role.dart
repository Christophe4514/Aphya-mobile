/// Profils avec lesquels on peut se connecter à Aphya.
enum UserRole {
  patient('Patient'),
  doctor('Médecin'),
  pharmacy('Pharmacie'),
  bloodBank('Banque de sang');

  const UserRole(this.label);

  final String label;
}

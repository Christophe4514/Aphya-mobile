/// Profils avec lesquels on peut se connecter à APHYA (codes identiques au serveur).
enum UserRole {
  patient('Patient', 'patient'),
  doctor('Médecin', 'doctor'),
  pharmacy('Pharmacie', 'pharmacy'),
  bloodBank('Banque de sang', 'blood_bank'),
  emergency('Urgences', 'emergency');

  const UserRole(this.label, this.code);

  final String label;
  final String code;

  static UserRole fromCode(String? code) => UserRole.values.firstWhere(
    (r) => r.code == code,
    orElse: () => UserRole.patient,
  );
}

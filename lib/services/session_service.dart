import '../models/user_role.dart';

class SessionService {
  SessionService._();

  static final SessionService instance = SessionService._();

  UserRole? currentRole;

  String? currentUserEmail;

  // For now every normal EV user will be assigned EV-01.
  // Later Firebase will provide this dynamically.
  String assignedVehicleId = 'EV-01';

  bool get isLoggedIn => currentRole != null;

  bool get isUser => currentRole == UserRole.user;

  bool get isFleetOwner => currentRole == UserRole.fleetOwner;

  void login({required UserRole role, required String email}) {
    currentRole = role;
    currentUserEmail = email;

    if (role == UserRole.user) {
      assignedVehicleId = 'EV-01';
    }
  }

  void logout() {
    currentRole = null;
    currentUserEmail = null;

    assignedVehicleId = 'EV-01';
  }
}

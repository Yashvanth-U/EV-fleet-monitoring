enum UserRole { user, fleetOwner }

extension UserRoleExtension on UserRole {
  String get displayName {
    switch (this) {
      case UserRole.user:
        return 'EV User';

      case UserRole.fleetOwner:
        return 'Fleet Owner';
    }
  }
}

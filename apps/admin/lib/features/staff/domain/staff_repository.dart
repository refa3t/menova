import '../../auth/domain/admin_access.dart';
import 'staff_member.dart';

/// Staff records (P3-01), owner only. Like every admin change, each write
/// goes with its audit entry in one atomic write; the rules refuse any write
/// without it, and any role other than [grantableStaffRoles].
abstract interface class StaffRepository {
  /// Every staff record, by email.
  Stream<List<StaffMember>> watch();

  /// Adds [email] with [role], or changes the role of an existing record
  /// ([before] is its current state).
  Future<void> save({
    required Granted who,
    required String email,
    required String role,
    StaffMember? before,
  });

  /// Removes [member], recorded under [StaffMember.removalAuditId].
  Future<void> remove({required Granted who, required StaffMember member});
}

/// The role a staff record grants to the signed-in user (read on sign-in
/// for access; the user may read their own record only).
abstract interface class StaffRoleLookup {
  /// The `role` of the record for [email] (null without a record), live.
  /// Errors when the record cannot be read.
  Stream<Object?> watchRole(String email);
}

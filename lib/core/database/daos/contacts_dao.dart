import 'package:drift/drift.dart';

import '../database.dart';
import '../tables.dart';

part 'contacts_dao.g.dart';

/// CRUD for parent-approved contacts (emergency + quick-dial).
@DriftAccessor(tables: [ApprovedContacts])
class ContactsDao extends DatabaseAccessor<AppDatabase> with _$ContactsDaoMixin {
  ContactsDao(super.db);

  Stream<List<ApprovedContact>> watchActive() =>
      (select(approvedContacts)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .watch();

  Future<List<ApprovedContact>> active() =>
      (select(approvedContacts)
            ..where((t) => t.isActive.equals(true))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

  Future<int> addContact({
    required String displayName,
    required String phoneNumber,
    String? relationshipLabel,
    bool isOfficialEmergency = false,
  }) async {
    return into(approvedContacts).insert(ApprovedContactsCompanion.insert(
      displayName: displayName,
      phoneNumber: phoneNumber,
      relationshipLabel: Value(relationshipLabel),
      isOfficialEmergency: Value(isOfficialEmergency),
    ));
  }

  Future<void> updateContact(ApprovedContact contact) async {
    await update(approvedContacts).replace(contact);
  }

  Future<void> deleteContact(int id) async =>
      (delete(approvedContacts)..where((t) => t.id.equals(id))).go();

  Future<void> setContactActive(int id, bool active) async {
    await (update(approvedContacts)..where((t) => t.id.equals(id)))
        .write(ApprovedContactsCompanion(isActive: Value(active)));
  }
}

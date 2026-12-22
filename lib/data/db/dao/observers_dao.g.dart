// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'observers_dao.dart';

// ignore_for_file: type=lint
mixin _$ObserversDaoMixin on DatabaseAccessor<AppDatabase> {
  $TObserversTable get tObservers => attachedDatabase.tObservers;
  ObserversDaoManager get managers => ObserversDaoManager(this);
}

class ObserversDaoManager {
  final _$ObserversDaoMixin _db;
  ObserversDaoManager(this._db);
  $$TObserversTableTableManager get tObservers =>
      $$TObserversTableTableManager(_db.attachedDatabase, _db.tObservers);
}

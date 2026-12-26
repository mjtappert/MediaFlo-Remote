import 'dart:math';

import 'package:flutter/foundation.dart';

import 'computer.dart';
import 'storage.dart';

/// The computers this app controls, saved in secure storage.
class ComputerStore extends ChangeNotifier {
  ComputerStore(this._storage);

  static const _computersKey = 'computers';
  static const _selectedKey = 'selected';

  final Storage _storage;
  List<Computer> _computers = [];
  String? _selectedId;

  List<Computer> get computers => List.unmodifiable(_computers);

  Computer? get selected {
    for (final c in _computers) {
      if (c.id == _selectedId) return c;
    }
    return _computers.isEmpty ? null : _computers.first;
  }

  Future<void> load() async {
    _computers = Computer.decodeAll(await _storage.read(_computersKey));
    _selectedId = await _storage.read(_selectedKey);
    notifyListeners();
  }

  /// Saves a new computer and makes it the selected one.
  Future<Computer> add({
    required String name,
    required String address,
    required int port,
    required String code,
    String lanAddress = '',
    String fingerprint = '',
  }) async {
    final computer = Computer(
      id: _newId(),
      name: name.trim().isEmpty ? address.trim() : name.trim(),
      address: address.trim(),
      port: port,
      code: code,
      lanAddress: lanAddress.trim(),
      fingerprint: fingerprint,
    );
    _computers = [..._computers, computer];
    _selectedId = computer.id;
    await _save();
    return computer;
  }

  Future<void> update(Computer computer) async {
    _computers = [for (final c in _computers) c.id == computer.id ? computer : c];
    await _save();
  }

  Future<void> remove(String id) async {
    _computers = _computers.where((c) => c.id != id).toList();
    if (_selectedId == id) _selectedId = null;
    await _save();
  }

  Future<void> select(String id) async {
    if (_selectedId == id) return;
    _selectedId = id;
    await _save();
  }

  Future<void> _save() async {
    await _storage.write(_computersKey, Computer.encodeAll(_computers));
    await _storage.write(_selectedKey, _selectedId);
    notifyListeners();
  }

  static String _newId() {
    final random = Random.secure();
    return List.generate(12, (_) => random.nextInt(16).toRadixString(16)).join();
  }
}

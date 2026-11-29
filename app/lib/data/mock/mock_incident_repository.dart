import 'dart:convert';
import 'package:flutter/services.dart';
import '../../models/incident.dart';
import '../../models/note.dart';
import '../repositories/incident_repository.dart';
import 'mock_config.dart';

class MockIncidentRepository implements IncidentRepository {
  List<Incident>? _cachedIncidents;

  Future<void> _ensureLoaded() async {
    if (_cachedIncidents != null) return;
    try {
      final jsonString = await rootBundle.loadString('assets/mock/incidents.json');
      final List<dynamic> list = json.decode(jsonString) as List<dynamic>;
      _cachedIncidents = list.map((e) => Incident.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      // Fallback in case rootBundle is not initialized or in isolated widget tests
      _cachedIncidents = [];
    }
  }

  @override
  Future<List<Incident>> getIncidents({
    String? severity,
    String? category,
    String? status,
    String? query,
  }) async {
    if (MockConfig.simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: MockConfig.simulatedDelayMs));
    }
    if (MockConfig.forceError) {
      throw Exception('Something went wrong. Check your connection and try again.');
    }
    if (MockConfig.forceEmpty) {
      return [];
    }

    await _ensureLoaded();
    var results = List<Incident>.from(_cachedIncidents ?? []);

    if (severity != null && severity.isNotEmpty && severity.toLowerCase() != 'all') {
      results = results.where((i) => i.severity.label.toLowerCase() == severity.toLowerCase()).toList();
    }

    if (category != null && category.isNotEmpty && category.toLowerCase() != 'all') {
      results = results.where((i) => i.attackCategory.toLowerCase() == category.toLowerCase()).toList();
    }

    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      results = results.where((i) => i.status.label.toLowerCase() == status.toLowerCase()).toList();
    }

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      results = results.where((i) {
        final matchesId = i.id.toString().contains(q);
        final matchesCategory = i.attackCategory.toLowerCase().contains(q);
        final matchesFamily = i.family?.toLowerCase().contains(q) ?? false;
        final matchesSource = i.sourceId.toLowerCase().contains(q);
        return matchesId || matchesCategory || matchesFamily || matchesSource;
      }).toList();
    }

    // Sort newest first
    results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return results;
  }

  @override
  Future<Incident> getIncident(int id) async {
    if (MockConfig.simulatedDelayMs > 0) {
      await Future.delayed(Duration(milliseconds: MockConfig.simulatedDelayMs));
    }
    if (MockConfig.forceError) {
      throw Exception('Something went wrong. Check your connection and try again.');
    }

    await _ensureLoaded();
    final incident = _cachedIncidents?.firstWhere(
      (i) => i.id == id,
      orElse: () => throw Exception('Incident not found'),
    );

    if (incident == null) throw Exception('Incident not found');
    return incident;
  }

  @override
  Future<Incident> updateStatus(int id, IncidentStatus status) async {
    await _ensureLoaded();
    final index = _cachedIncidents?.indexWhere((i) => i.id == id) ?? -1;
    if (index == -1) throw Exception('Incident not found');

    final updated = _cachedIncidents![index].copyWith(status: status);
    _cachedIncidents![index] = updated;
    return updated;
  }

  @override
  Future<Note> addNote(int id, String text, String author) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      throw Exception('Write a note first');
    }

    await _ensureLoaded();
    final index = _cachedIncidents?.indexWhere((i) => i.id == id) ?? -1;
    if (index == -1) throw Exception('Incident not found');

    final current = _cachedIncidents![index];
    final newNote = Note(
      id: DateTime.now().millisecondsSinceEpoch,
      userName: author,
      noteText: trimmed,
      createdAt: DateTime.now(),
    );

    final updatedNotes = [newNote, ...current.notes];
    _cachedIncidents![index] = current.copyWith(notes: updatedNotes);
    return newNote;
  }
}

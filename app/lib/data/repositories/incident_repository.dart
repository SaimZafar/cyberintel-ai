import '../../models/incident.dart';
import '../../models/note.dart';

abstract class IncidentRepository {
  Future<List<Incident>> getIncidents({
    String? severity,
    String? category,
    String? status,
    String? query,
  });

  Future<Incident> getIncident(int id);

  Future<Incident> updateStatus(int id, IncidentStatus status);

  Future<Note> addNote(int id, String text, String author);
}

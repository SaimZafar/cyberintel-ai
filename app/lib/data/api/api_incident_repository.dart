import '../../models/incident.dart';
import '../../models/note.dart';
import '../repositories/incident_repository.dart';
import 'api_client.dart';

/// Real incidents from the backend. Same interface as the mock, so no screen changes.
class ApiIncidentRepository implements IncidentRepository {
  ApiIncidentRepository(this._api);
  final ApiClient _api;

  @override
  Future<List<Incident>> getIncidents({
    String? severity,
    String? category,
    String? status,
    String? query,
  }) async {
    try {
      final res = await _api.dio.get('/incidents', queryParameters: {
        if (severity != null && severity.isNotEmpty) 'severity': severity,
        if (category != null && category.isNotEmpty) 'category': category,
        if (status != null && status.isNotEmpty) 'status': status,
        if (query != null && query.trim().isNotEmpty) 'query': query.trim(),
        'limit': 200,
      });
      final items = (res.data as Map<String, dynamic>)['items'] as List<dynamic>;
      return items.map((e) => Incident.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<Incident> getIncident(int id) async {
    try {
      final res = await _api.dio.get('/incidents/$id');
      return Incident.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  @override
  Future<Incident> updateStatus(int id, IncidentStatus status) async {
    try {
      final res = await _api.dio.patch('/incidents/$id/status', data: {'status': status.label});
      return Incident.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }

  /// The server records the signed-in user as the author, so [author] is not sent.
  @override
  Future<Note> addNote(int id, String text, String author) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) throw Exception('Write a note first');
    try {
      final res = await _api.dio.post('/incidents/$id/notes', data: {'text': trimmed});
      return Note.fromJson(res.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception(ApiClient.messageFor(e));
    }
  }
}
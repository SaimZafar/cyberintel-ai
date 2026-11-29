class Note {
  final int id;
  final String userName;
  final String noteText;
  final DateTime createdAt;

  const Note({
    required this.id,
    required this.userName,
    required this.noteText,
    required this.createdAt,
  });

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as int? ?? 0,
      userName: json['user_name'] as String? ?? 'Analyst',
      noteText: json['note_text'] as String? ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_name': userName,
        'note_text': noteText,
        'created_at': createdAt.toIso8601String(),
      };

  Note copyWith({
    int? id,
    String? userName,
    String? noteText,
    DateTime? createdAt,
  }) {
    return Note(
      id: id ?? this.id,
      userName: userName ?? this.userName,
      noteText: noteText ?? this.noteText,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

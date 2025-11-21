class NoteModel {
  String id;
  String title;
  String body;
  String linkedType; // invoice, client, estimate, standalone
  String? linkedId;

  NoteModel({required this.id, required this.title, this.body = '', this.linkedType = 'standalone', this.linkedId});

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'body': body,
        'linked_type': linkedType,
        'linked_id': linkedId,
      };

  factory NoteModel.fromMap(Map<String, dynamic> m) => NoteModel(
        id: m['id'] as String,
        title: m['title'] as String,
        body: m['body'] as String? ?? '',
        linkedType: m['linked_type'] as String? ?? 'standalone',
        linkedId: m['linked_id'] as String?,
      );
}

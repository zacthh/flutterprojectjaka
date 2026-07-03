class BatchModel {
  final int id;
  final String name;

  BatchModel({required this.id, required this.name});

  factory BatchModel.fromJson(Map<String, dynamic> json) {
    final id =
        json['id'] is int ? json['id'] as int : int.tryParse('${json['id']}') ?? 0;
    final batchKe = json['batch_ke']?.toString();
    final name =
        json['name']?.toString() ??
        (batchKe != null && batchKe.isNotEmpty
            ? 'Batch $batchKe'
            : 'Batch $id');
    return BatchModel(id: id, name: name);
  }
}

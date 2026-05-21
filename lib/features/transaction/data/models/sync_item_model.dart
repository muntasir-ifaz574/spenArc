class SyncItemModel {
  final int? id;
  final String transactionId;
  final String action;
  final String payload;
  final int timestamp;

  const SyncItemModel({
    this.id,
    required this.transactionId,
    required this.action,
    required this.payload,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'transactionId': transactionId,
      'action': action,
      'payload': payload,
      'timestamp': timestamp,
    };
  }

  factory SyncItemModel.fromMap(Map<String, dynamic> map) {
    return SyncItemModel(
      id: map['id'] as int?,
      transactionId: map['transactionId'] as String,
      action: map['action'] as String,
      payload: map['payload'] as String,
      timestamp: map['timestamp'] as int,
    );
  }
}

enum CallStatus {
  idle,
  outgoing,
  incoming,
  joining,
  active,
  ended,
  rejected,
  missed
}

enum CallType {
  voice,
  video
}

class CallModel {
  final String callId;
  final String channelName;
  final String callerId;
  final String callerName;
  final String? callerAvatar;
  final String calleeId;
  final String calleeName;
  final String? calleeAvatar;
  final CallType type;
  final CallStatus status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? durationSeconds;

  CallModel({
    required this.callId,
    required this.channelName,
    required this.callerId,
    required this.callerName,
    this.callerAvatar,
    required this.calleeId,
    required this.calleeName,
    this.calleeAvatar,
    this.type = CallType.voice,
    this.status = CallStatus.idle,
    required this.startedAt,
    this.endedAt,
    this.durationSeconds,
  });

  // تحويل إلى JSON لتخزينه في التاريخ
  Map<String, dynamic> toJson() => {
        'callId': callId,
        'channelName': channelName,
        'callerId': callerId,
        'callerName': callerName,
        'callerAvatar': callerAvatar,
        'calleeId': calleeId,
        'calleeName': calleeName,
        'calleeAvatar': calleeAvatar,
        'type': type.index,
        'status': status.index,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt?.toIso8601String(),
        'durationSeconds': durationSeconds,
      };

  factory CallModel.fromJson(Map<String, dynamic> json) => CallModel(
        callId: json['callId'],
        channelName: json['channelName'],
        callerId: json['callerId'],
        callerName: json['callerName'],
        callerAvatar: json['callerAvatar'],
        calleeId: json['calleeId'],
        calleeName: json['calleeName'],
        calleeAvatar: json['calleeAvatar'],
        type: CallType.values[json['type']],
        status: CallStatus.values[json['status']],
        startedAt: DateTime.parse(json['startedAt']),
        endedAt: json['endedAt'] != null
            ? DateTime.parse(json['endedAt'])
            : null,
        durationSeconds: json['durationSeconds'],
      );
}
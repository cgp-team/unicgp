class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.nickname,
    required this.avatar,
    required this.mobile,
  });

  final int id;
  final String nickname;
  final String? avatar;
  final String? mobile;

  factory MemberProfile.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! num) throw const FormatException('用户编号无效');
    final nickname = json['nickname']?.toString();
    return MemberProfile(
      id: id.toInt(),
      nickname: nickname?.isNotEmpty == true ? nickname! : '客货邮用户',
      avatar: json['avatar']?.toString(),
      mobile: json['mobile']?.toString(),
    );
  }
}

class Notice {
  const Notice({required this.id, required this.title, required this.content});

  final int id;
  final String title;
  final String? content;

  factory Notice.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title']?.toString();
    if (id is! num || title == null || title.isEmpty) {
      throw const FormatException('公告格式无效');
    }
    return Notice(
        id: id.toInt(), title: title, content: json['content']?.toString());
  }
}

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../widgets/tcord_logo_mark.dart';
import 'discord_guild_service.dart';

class GuildDashboardScreen extends StatelessWidget {
  const GuildDashboardScreen({
    super.key,
    required this.guild,
    required this.botToken,
    this.fetchChannels = fetchDiscordGuildChannels,
    this.fetchRoles = fetchDiscordGuildRoles,
    this.createChannel = createDiscordGuildChannel,
    this.createRole = createDiscordGuildRole,
    this.deleteChannel = deleteDiscordGuildChannel,
    this.deleteRole = deleteDiscordGuildRole,
    this.sendMessage = sendDiscordGuildMessage,
    this.banMember = banDiscordGuildMember,
  });

  final DiscordGuild guild;
  final String botToken;
  final Future<List<DiscordChannel>> Function(String token, String guildId)
  fetchChannels;
  final Future<List<DiscordRole>> Function(String token, String guildId)
  fetchRoles;
  final CreateGuildChannel createChannel;
  final CreateGuildRole createRole;
  final DeleteGuildChannel deleteChannel;
  final DeleteGuildRole deleteRole;
  final SendGuildMessage sendMessage;
  final BanGuildMember banMember;

  static const _sections = <_DashboardSection>[
    _DashboardSection(
      'إنشاء رومات',
      Icons.add_box_rounded,
      action: _DashboardAction.createChannel,
    ),
    _DashboardSection(
      'رسائل',
      Icons.chat_bubble_rounded,
      action: _DashboardAction.sendMessage,
    ),
    _DashboardSection(
      'إنشاء رولات',
      Icons.shield_rounded,
      action: _DashboardAction.createRole,
    ),
    _DashboardSection(
      'حذف الرومات',
      Icons.delete_sweep_rounded,
      action: _DashboardAction.deleteChannel,
    ),
    _DashboardSection(
      'حذف الرولات',
      Icons.delete_forever_rounded,
      action: _DashboardAction.deleteRole,
    ),
    _DashboardSection(
      'حظر الأعضاء',
      Icons.block_rounded,
      action: _DashboardAction.banMember,
    ),
  ];

  void _openSection(BuildContext context, _DashboardSection section) {
    final dialog = switch (section.action) {
      _DashboardAction.createChannel => _CreateChannelDialog(
        guildId: guild.id,
        botToken: botToken,
        createChannel: createChannel,
      ),
      _DashboardAction.sendMessage => _ChannelActionDialog(
        guild: guild,
        botToken: botToken,
        action: _ChannelAction.sendMessage,
        fetchChannels: fetchChannels,
        sendMessage: sendMessage,
        deleteChannel: deleteChannel,
      ),
      _DashboardAction.createRole => _CreateRoleDialog(
        guild: guild,
        botToken: botToken,
        createRole: createRole,
      ),
      _DashboardAction.deleteChannel => _ChannelActionDialog(
        guild: guild,
        botToken: botToken,
        action: _ChannelAction.delete,
        fetchChannels: fetchChannels,
        sendMessage: sendMessage,
        deleteChannel: deleteChannel,
      ),
      _DashboardAction.deleteRole => _DeleteRoleDialog(
        guild: guild,
        botToken: botToken,
        fetchRoles: fetchRoles,
        deleteRole: deleteRole,
      ),
      _DashboardAction.banMember => _BanMemberDialog(
        guild: guild,
        botToken: botToken,
        banMember: banMember,
      ),
    };
    showDialog<void>(context: context, builder: (_) => dialog);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF151515),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1C1C),
        foregroundColor: const Color(0xFFF2F2F2),
        centerTitle: true,
        leading: IconButton(
          key: const ValueKey<String>('guild-dashboard-back-button'),
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const TCordLogoMark(
          key: ValueKey<String>('guild-dashboard-logo'),
          markKey: ValueKey<String>('guild-dashboard-logo-mark'),
          width: 70,
          height: 48,
        ),
      ),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'إدارة السيرفر',
                      style: TextStyle(
                        color: Color(0xFFF2F2F2),
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      guild.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFB8B8B8),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  key: const ValueKey<String>('guild-dashboard-options'),
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.35,
                  ),
                  itemCount: _sections.length,
                  itemBuilder: (context, index) {
                    final section = _sections[index];
                    return Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        key: ValueKey<String>('guild-dashboard-${index + 1}'),
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _openSection(context, section),
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF6588D5), Color(0xFF4F72BF)],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x332D467C),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(section.icon, size: 27, color: Colors.white),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                child: Text(
                                  section.label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateChannelDialog extends StatefulWidget {
  const _CreateChannelDialog({
    required this.guildId,
    required this.botToken,
    required this.createChannel,
  });

  final String guildId;
  final String botToken;
  final CreateGuildChannel createChannel;

  @override
  State<_CreateChannelDialog> createState() => _CreateChannelDialogState();
}

class _CreateChannelDialogState extends State<_CreateChannelDialog> {
  static const _maxChannelsPerRequest = 20;

  final _channelCountController = TextEditingController(text: '1');
  final _channelNameController = TextEditingController();
  bool _isCreating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _channelCountController.dispose();
    _channelNameController.dispose();
    super.dispose();
  }

  void _clearError(String value) {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _createChannels() async {
    final count = int.tryParse(_channelCountController.text);
    if (count == null || count < 1 || count > _maxChannelsPerRequest) {
      setState(() {
        _errorMessage = 'حدد عددًا من 1 إلى $_maxChannelsPerRequest رومات.';
      });
      return;
    }

    final enteredName = _channelNameController.text.trim();
    final name = enteredName.isEmpty ? 'tcord-tool' : enteredName;
    if (name.length > 100) {
      setState(() {
        _errorMessage = 'يجب ألا يتجاوز اسم الروم 100 حرف.';
      });
      return;
    }

    setState(() {
      _isCreating = true;
      _errorMessage = null;
    });

    var createdCount = 0;
    try {
      for (var index = 0; index < count; index++) {
        await widget.createChannel(widget.botToken, widget.guildId, name);
        createdCount++;
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            count == 1
                ? 'تم إنشاء الروم بنجاح.'
                : 'تم إنشاء جميع الرومات ($count) بنجاح.',
          ),
        ),
      );
    } on DiscordGuildException catch (error) {
      if (!mounted) return;
      _handleCreationError(createdCount, count, error.message);
    } on http.ClientException catch (error) {
      if (!mounted) return;
      _handleCreationError(
        createdCount,
        count,
        'تعذر الاتصال بخدمة TCord: ${error.message}',
      );
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }

  void _handleCreationError(
    int createdCount,
    int requestedCount,
    String error,
  ) {
    setState(() {
      if (createdCount > 0) {
        final remainingCount = requestedCount - createdCount;
        _channelCountController.text = '$remainingCount';
        _errorMessage =
            'تم إنشاء $createdCount من $requestedCount رومات. '
            'أكمل إنشاء الباقي: $error';
      } else {
        _errorMessage = error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF222222),
      scrollable: true,
      title: const Text(
        'إنشاء رومات نصية',
        textDirection: TextDirection.rtl,
        style: TextStyle(color: Color(0xFFF2F2F2)),
      ),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey<String>('new-channel-count-field'),
              controller: _channelCountController,
              keyboardType: TextInputType.number,
              onChanged: _clearError,
              decoration: const InputDecoration(
                labelText: 'عدد الرومات (من 1 إلى 20)',
                hintText: '1',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey<String>('new-channel-name-field'),
              controller: _channelNameController,
              maxLength: 100,
              onChanged: _clearError,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'اسم الروم',
                hintText: 'اتركه فارغًا لاستخدام tcord-tool',
              ),
            ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                key: const ValueKey<String>('create-channel-error'),
                style: const TextStyle(color: Color(0xFFFF777F)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-create-channel'),
          onPressed: _isCreating ? null : _createChannels,
          child: _isCreating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('إنشاء'),
        ),
      ],
    );
  }
}

class _DashboardSection {
  const _DashboardSection(this.label, this.icon, {required this.action});

  final String label;
  final IconData icon;
  final _DashboardAction action;
}

enum _DashboardAction {
  createChannel,
  sendMessage,
  createRole,
  deleteChannel,
  deleteRole,
  banMember,
}

enum _ChannelAction { sendMessage, delete }

class _CreateRoleDialog extends StatefulWidget {
  const _CreateRoleDialog({
    required this.guild,
    required this.botToken,
    required this.createRole,
  });

  final DiscordGuild guild;
  final String botToken;
  final CreateGuildRole createRole;

  @override
  State<_CreateRoleDialog> createState() => _CreateRoleDialogState();
}

class _CreateRoleDialogState extends State<_CreateRoleDialog> {
  final _nameController = TextEditingController();
  bool _isCreating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _createRole() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || name.length > 100) {
      setState(
        () => _errorMessage = 'اسم الرتبة يجب أن يكون من 1 إلى 100 حرف.',
      );
      return;
    }

    setState(() {
      _isCreating = true;
      _errorMessage = null;
    });
    try {
      await widget.createRole(widget.botToken, widget.guild.id, name);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم إنشاء الرتبة.')));
    } on DiscordGuildException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on http.ClientException {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر الاتصال بخدمة Railway.');
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF222222),
      title: const Text(
        'إنشاء رتبة',
        textDirection: TextDirection.rtl,
        style: TextStyle(color: Color(0xFFF2F2F2)),
      ),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey<String>('new-role-name-field'),
              controller: _nameController,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'اسم الرتبة'),
            ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                key: const ValueKey<String>('create-role-error'),
                style: const TextStyle(color: Color(0xFFFF777F)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isCreating ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-create-role'),
          onPressed: _isCreating ? null : _createRole,
          child: _isCreating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('إنشاء'),
        ),
      ],
    );
  }
}

class _ChannelActionDialog extends StatefulWidget {
  const _ChannelActionDialog({
    required this.guild,
    required this.botToken,
    required this.action,
    required this.fetchChannels,
    required this.sendMessage,
    required this.deleteChannel,
  });

  final DiscordGuild guild;
  final String botToken;
  final _ChannelAction action;
  final Future<List<DiscordChannel>> Function(String token, String guildId)
  fetchChannels;
  final SendGuildMessage sendMessage;
  final DeleteGuildChannel deleteChannel;

  @override
  State<_ChannelActionDialog> createState() => _ChannelActionDialogState();
}

class _ChannelActionDialogState extends State<_ChannelActionDialog> {
  final _messageController = TextEditingController();
  List<DiscordChannel> _channels = [];
  String? _selectedChannelId;
  String? _errorMessage;
  bool _isLoadingChannels = true;
  bool _isSubmitting = false;

  bool get _isDeleting => widget.action == _ChannelAction.delete;

  String _channelLabel(DiscordChannel channel) {
    if (!_isDeleting) return '#${channel.name}';
    final type = switch (channel.type) {
      0 => 'نصي',
      2 => 'صوتي',
      4 => 'فئة',
      5 => 'إعلانات',
      13 => 'مسرح',
      15 => 'منتدى',
      16 => 'وسائط',
      _ => 'قناة',
    };
    return '$type: ${channel.name}';
  }

  @override
  void initState() {
    super.initState();
    _loadChannels();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadChannels() async {
    try {
      final channels = await widget.fetchChannels(
        widget.botToken,
        widget.guild.id,
      );
      if (!mounted) return;
      setState(() {
        _channels = channels
            .where((channel) => _isDeleting || [0, 5].contains(channel.type))
            .toList(growable: false);
        _selectedChannelId = _isDeleting || _channels.isEmpty
            ? null
            : _channels.first.id;
        _isLoadingChannels = false;
      });
    } on DiscordGuildException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoadingChannels = false;
        });
      }
    } on http.ClientException {
      if (mounted) {
        setState(() {
          _errorMessage = 'تعذر الاتصال بخدمة Railway.';
          _isLoadingChannels = false;
        });
      }
    } on FormatException {
      if (mounted) {
        setState(() {
          _errorMessage = 'استجابة غير متوقعة من خدمة Railway.';
          _isLoadingChannels = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    final channelId = _selectedChannelId;
    if (channelId == null) {
      setState(
        () => _errorMessage = _isDeleting
            ? 'اختر الروم الذي تريد حذفه.'
            : 'لا يوجد روم مناسب في هذا السيرفر.',
      );
      return;
    }
    final channel = _channels.firstWhere((item) => item.id == channelId);
    if (_isDeleting) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF222222),
          title: const Text(
            'تأكيد حذف الروم',
            style: TextStyle(color: Color(0xFFF2F2F2)),
          ),
          content: Text(
            'سيتم حذف #${channel.name} من ${widget.guild.name}. لا يمكن التراجع عن ذلك.',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Color(0xFFD0D0D0)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('حذف الروم'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    } else {
      final message = _messageController.text.trim();
      if (message.isEmpty || message.length > 2000) {
        setState(
          () => _errorMessage = 'الرسالة يجب أن تكون من 1 إلى 2000 حرف.',
        );
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      if (_isDeleting) {
        await widget.deleteChannel(widget.botToken, widget.guild.id, channelId);
      } else {
        await widget.sendMessage(
          widget.botToken,
          widget.guild.id,
          channelId,
          _messageController.text.trim(),
        );
      }
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(_isDeleting ? 'تم حذف الروم.' : 'تم إرسال الرسالة.'),
        ),
      );
    } on DiscordGuildException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on http.ClientException {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر الاتصال بخدمة Railway.');
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isDeleting ? 'حذف روم' : 'إرسال رسالة';
    return AlertDialog(
      backgroundColor: const Color(0xFF222222),
      scrollable: true,
      title: Text(
        title,
        textDirection: TextDirection.rtl,
        style: const TextStyle(color: Color(0xFFF2F2F2)),
      ),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isLoadingChannels)
              const Center(child: CircularProgressIndicator())
            else if (_channels.isEmpty)
              const Text(
                'لا توجد رومات مناسبة في هذا السيرفر.',
                style: TextStyle(color: Color(0xFFD0D0D0)),
              )
            else if (_isDeleting)
              RadioGroup<String>(
                groupValue: _selectedChannelId,
                onChanged: (value) {
                  if (!_isSubmitting) {
                    setState(() => _selectedChannelId = value);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'اختر الروم الذي تريد حذفه:',
                      style: TextStyle(color: Color(0xFFD0D0D0)),
                    ),
                    for (final channel in _channels)
                      RadioListTile<String>(
                        key: ValueKey<String>('delete-channel-${channel.id}'),
                        value: channel.id,
                        title: Text(_channelLabel(channel)),
                      ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                key: const ValueKey<String>('channel-picker'),
                initialValue: _selectedChannelId,
                decoration: const InputDecoration(labelText: 'اختر الروم'),
                items: [
                  for (final channel in _channels)
                    DropdownMenuItem(
                      value: channel.id,
                      child: Text(_channelLabel(channel)),
                    ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _selectedChannelId = value),
              ),
            if (!_isDeleting) ...[
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey<String>('message-content-field'),
                controller: _messageController,
                maxLength: 2000,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'نص الرسالة'),
              ),
            ],
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                key: const ValueKey<String>('channel-action-error'),
                style: const TextStyle(color: Color(0xFFFF777F)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: const Text('إغلاق'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-channel-action'),
          onPressed: _isLoadingChannels || _isSubmitting || _channels.isEmpty
              ? null
              : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isDeleting ? 'حذف' : 'إرسال'),
        ),
      ],
    );
  }
}

class _DeleteRoleDialog extends StatefulWidget {
  const _DeleteRoleDialog({
    required this.guild,
    required this.botToken,
    required this.fetchRoles,
    required this.deleteRole,
  });

  final DiscordGuild guild;
  final String botToken;
  final Future<List<DiscordRole>> Function(String token, String guildId)
  fetchRoles;
  final DeleteGuildRole deleteRole;

  @override
  State<_DeleteRoleDialog> createState() => _DeleteRoleDialogState();
}

class _DeleteRoleDialogState extends State<_DeleteRoleDialog> {
  List<DiscordRole> _roles = [];
  String? _selectedRoleId;
  String? _errorMessage;
  bool _isLoading = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadRoles();
  }

  Future<void> _loadRoles() async {
    try {
      final roles = await widget.fetchRoles(widget.botToken, widget.guild.id);
      if (!mounted) return;
      setState(() {
        _roles = roles
            .where((role) => role.id != widget.guild.id && !role.isManaged)
            .toList(growable: false);
        _selectedRoleId = _roles.isEmpty ? null : _roles.first.id;
        _isLoading = false;
      });
    } on DiscordGuildException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoading = false;
        });
      }
    } on http.ClientException {
      if (mounted) {
        setState(() {
          _errorMessage = 'تعذر الاتصال بخدمة Railway.';
          _isLoading = false;
        });
      }
    } on FormatException {
      if (mounted) {
        setState(() {
          _errorMessage = 'استجابة غير متوقعة من خدمة Railway.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _deleteRole() async {
    final roleId = _selectedRoleId;
    if (roleId == null) {
      setState(() => _errorMessage = 'لا توجد رتبة قابلة للحذف.');
      return;
    }
    final role = _roles.firstWhere((item) => item.id == roleId);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF222222),
        title: const Text(
          'تأكيد حذف الرتبة',
          style: TextStyle(color: Color(0xFFF2F2F2)),
        ),
        content: Text(
          'سيتم حذف رتبة "${role.name}" من ${widget.guild.name}. لا يمكن التراجع عن ذلك.',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFD0D0D0)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حذف الرتبة'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });
    try {
      await widget.deleteRole(widget.botToken, widget.guild.id, roleId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم حذف الرتبة.')));
    } on DiscordGuildException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on http.ClientException {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر الاتصال بخدمة Railway.');
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF222222),
      title: const Text(
        'حذف رتبة',
        textDirection: TextDirection.rtl,
        style: TextStyle(color: Color(0xFFF2F2F2)),
      ),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_roles.isEmpty)
              const Text(
                'لا توجد رتب عادية قابلة للحذف.',
                style: TextStyle(color: Color(0xFFD0D0D0)),
              )
            else
              DropdownButtonFormField<String>(
                key: const ValueKey<String>('role-picker'),
                initialValue: _selectedRoleId,
                decoration: const InputDecoration(labelText: 'اختر الرتبة'),
                items: [
                  for (final role in _roles)
                    DropdownMenuItem(value: role.id, child: Text(role.name)),
                ],
                onChanged: _isDeleting
                    ? null
                    : (value) => setState(() => _selectedRoleId = value),
              ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                key: const ValueKey<String>('delete-role-error'),
                style: const TextStyle(color: Color(0xFFFF777F)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : () => Navigator.of(context).pop(),
          child: const Text('إغلاق'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-delete-role'),
          onPressed: _isLoading || _isDeleting || _roles.isEmpty
              ? null
              : _deleteRole,
          child: _isDeleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('حذف'),
        ),
      ],
    );
  }
}

class _BanMemberDialog extends StatefulWidget {
  const _BanMemberDialog({
    required this.guild,
    required this.botToken,
    required this.banMember,
  });

  final DiscordGuild guild;
  final String botToken;
  final BanGuildMember banMember;

  @override
  State<_BanMemberDialog> createState() => _BanMemberDialogState();
}

class _BanMemberDialogState extends State<_BanMemberDialog> {
  final _userIdController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _errorMessage;
  bool _isBanning = false;

  @override
  void dispose() {
    _userIdController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _banMember() async {
    final userId = _userIdController.text.trim();
    if (!RegExp(r'^\d{17,20}$').hasMatch(userId)) {
      setState(() => _errorMessage = 'أدخل معرّف Discord صحيحًا للعضو.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF222222),
        title: const Text(
          'تأكيد حظر عضو واحد',
          style: TextStyle(color: Color(0xFFF2F2F2)),
        ),
        content: Text(
          'سيُحظر العضو $userId من ${widget.guild.name}. لن تُحذف رسائله. هل تريد المتابعة؟',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFD0D0D0)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('حظر العضو'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isBanning = true;
      _errorMessage = null;
    });
    try {
      await widget.banMember(
        widget.botToken,
        widget.guild.id,
        userId,
        _reasonController.text.trim(),
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('تم حظر العضو.')));
    } on DiscordGuildException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on http.ClientException {
      if (mounted) {
        setState(() => _errorMessage = 'تعذر الاتصال بخدمة Railway.');
      }
    } finally {
      if (mounted) setState(() => _isBanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF222222),
      scrollable: true,
      title: const Text(
        'حظر عضو',
        textDirection: TextDirection.rtl,
        style: TextStyle(color: Color(0xFFF2F2F2)),
      ),
      content: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey<String>('ban-member-id-field'),
              controller: _userIdController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'معرّف العضو'),
            ),
            TextField(
              key: const ValueKey<String>('ban-reason-field'),
              controller: _reasonController,
              maxLength: 512,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'السبب (اختياري)'),
            ),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                key: const ValueKey<String>('ban-member-error'),
                style: const TextStyle(color: Color(0xFFFF777F)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isBanning ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          key: const ValueKey<String>('confirm-ban-member'),
          onPressed: _isBanning ? null : _banMember,
          child: _isBanning
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('حظر'),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../widgets/tcord_logo_mark.dart';
import 'discord_guild_service.dart';
import 'guild_dashboard_screen.dart';

class GuildsScreen extends StatelessWidget {
  const GuildsScreen({
    super.key,
    required this.guilds,
    required this.botToken,
    this.fetchChannels = fetchDiscordGuildChannels,
    this.createChannel = createDiscordGuildChannel,
  });

  final List<DiscordGuild> guilds;
  final String botToken;
  final Future<List<DiscordChannel>> Function(String token, String guildId)
  fetchChannels;
  final CreateGuildChannel createChannel;

  static const _background = Color(0xFF151515);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1C1C1C),
        foregroundColor: const Color(0xFFF2F2F2),
        centerTitle: true,
        leading: IconButton(
          key: const ValueKey<String>('guilds-back-button'),
          tooltip: 'رجوع',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const KeyedSubtree(
          key: ValueKey<String>('guilds-screen-logo'),
          child: TCordLogoMark(
            width: 70,
            height: 48,
            markKey: ValueKey<String>('guilds-screen-logo-mark'),
          ),
        ),
      ),
      body: SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: guilds.isEmpty
              ? const Center(
                  child: Text(
                    'لم ينضم البوت إلى أي سيرفر بعد.',
                    style: TextStyle(color: Color(0xFFD0D0D0), fontSize: 15),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    const Text(
                      'اختر السيرفر الذي تريد عرضه',
                      style: TextStyle(
                        color: Color(0xFFF2F2F2),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final guild in guilds)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: const Color(0xFF222222),
                          borderRadius: BorderRadius.circular(13),
                          child: InkWell(
                            key: ValueKey<String>('guild-card-${guild.id}'),
                            borderRadius: BorderRadius.circular(13),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => GuildDashboardScreen(
                                  guild: guild,
                                  botToken: botToken,
                                  fetchChannels: fetchChannels,
                                  createChannel: createChannel,
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                textDirection: TextDirection.ltr,
                                children: [
                                  _GuildIcon(guild: guild),
                                  const SizedBox(width: 13),
                                  Expanded(
                                    child: Directionality(
                                      textDirection: TextDirection.rtl,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            guild.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFF0F0F0),
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                guild.isOwner
                                                    ? Icons.star_rounded
                                                    : Icons.person_rounded,
                                                size: 14,
                                                color: guild.isOwner
                                                    ? const Color(0xFFFFC857)
                                                    : const Color(0xFFB8B8B8),
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                guild.isOwner
                                                    ? 'مالك السيرفر'
                                                    : 'عضو',
                                                style: TextStyle(
                                                  color: guild.isOwner
                                                      ? const Color(0xFFFFC857)
                                                      : const Color(0xFFB8B8B8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 23,
                                    color: Color(0xFFB8B8B8),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _GuildIcon extends StatelessWidget {
  const _GuildIcon({required this.guild});

  final DiscordGuild guild;

  @override
  Widget build(BuildContext context) {
    final iconUri = guild.iconUri;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 48,
        height: 48,
        child: iconUri == null
            ? _placeholder()
            : Image.network(
                iconUri.toString(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _placeholder(),
              ),
      ),
    );
  }

  Widget _placeholder() {
    return const ColoredBox(
      color: Color(0xFF303030),
      child: Icon(Icons.dns_rounded, color: Color(0xFFB8B8B8)),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/catalog_api.dart';
import '../../core/config.dart';
import '../../core/streaming.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/glass.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required TitleCard this.card,
    this.season = 1,
    this.episode = 1,
    this.episodeTitle,
  })  : youtubeKey = null,
        trailerTitle = null;

  const PlayerScreen.trailer({super.key, required String this.youtubeKey, required String title})
      : card = null,
        season = 1,
        episode = 1,
        episodeTitle = null,
        trailerTitle = title;

  final TitleCard? card;
  final int season;
  final int episode;
  final String? episodeTitle;
  final String? youtubeKey;
  final String? trailerTitle;

  bool get isTrailer => youtubeKey != null;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  /// Remembered for the session, like the website's provider picker.
  static String _lastProviderId = streamProviders.first.id;

  late StreamServer _provider =
      streamProviders.firstWhere((p) => p.id == _lastProviderId, orElse: () => streamProviders.first);
  late final WebViewController _web;
  bool _loading = true;
  bool _chromeVisible = true;
  Timer? _hideTimer;
  String? _allowedHost;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _loading = false);
        },
        onNavigationRequest: (req) {
          // Embeds love to hijack the page with ad redirects: only the
          // player's own site may load in the main frame.
          if (!req.isMainFrame) return NavigationDecision.navigate;
          final host = Uri.tryParse(req.url)?.host ?? '';
          return _isAllowed(host) ? NavigationDecision.navigate : NavigationDecision.prevent;
        },
      ));

    _loadCurrent();
    _bumpChrome();

    if (!widget.isTrailer) {
      context
          .read<CatalogApi>()
          .logWatch(card: widget.card!, season: widget.season, episode: widget.episode, episodeTitle: widget.episodeTitle)
          .catchError((_) {});
    }
  }

  bool _isAllowed(String host) {
    if (widget.isTrailer) {
      return host.endsWith('youtube.com') || host.endsWith('youtube-nocookie.com') || host.endsWith('google.com');
    }
    final allowed = _allowedHost;
    return allowed != null && (host == allowed || host.endsWith('.$allowed'));
  }

  void _loadCurrent() {
    setState(() => _loading = true);
    if (widget.isTrailer) {
      _web.loadRequest(
        Uri.parse('https://www.youtube.com/embed/${widget.youtubeKey}?autoplay=1&playsinline=1&rel=0'),
        headers: {'Referer': AppConfig.apiBaseUrl},
      );
      return;
    }
    final c = widget.card!;
    final url = Uri.parse(_provider.build(c.tmdbId, c.mediaType, widget.season, widget.episode));
    final parts = url.host.split('.');
    _allowedHost = parts.length > 2 ? parts.sublist(parts.length - 2).join('.') : url.host;
    _web.loadRequest(url);
  }

  void _bumpChrome() {
    _hideTimer?.cancel();
    setState(() => _chromeVisible = true);
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _chromeVisible = false);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _pickProvider() async {
    _bumpChrome();
    final picked = await showModalBottomSheet<StreamServer>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Choose a server', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            ),
            const Text("If one doesn't load, try another.", style: TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: 8),
            ...streamProviders.map((p) => ListTile(
                  leading: Icon(
                    p.id == _provider.id ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: p.id == _provider.id ? AppColors.pink : AppColors.textFaint,
                  ),
                  title: Text(p.label),
                  onTap: () => Navigator.pop(ctx, p),
                )),
            const SizedBox(height: 8),
          ]),
        ),
      ),
    );
    if (picked != null && picked.id != _provider.id) {
      setState(() => _provider = picked);
      _lastProviderId = picked.id;
      _loadCurrent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.card;
    final title = widget.isTrailer
        ? '${widget.trailerTitle} · Trailer'
        : c!.isTv
            ? '${c.title} · S${widget.season}:E${widget.episode}${widget.episodeTitle != null ? '  ${widget.episodeTitle}' : ''}'
            : c.title;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(child: WebViewWidget(controller: _web)),
        if (_loading)
          const Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: Colors.black, child: Center(child: CircularProgressIndicator()))),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: _chromeVisible ? 1 : 0.25,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _ChromeButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 8),
                Flexible(
                  child: GestureDetector(
                    onTap: _bumpChrome,
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      child: _chromeVisible
                          ? Glass(
                              radius: 22,
                              opacity: 0.12,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                            )
                          : const SizedBox(height: 44),
                    ),
                  ),
                ),
                const Spacer(),
                if (!widget.isTrailer) ...[
                  _ChromeButton(icon: Icons.refresh_rounded, onTap: () {
                    _bumpChrome();
                    _loadCurrent();
                  }),
                  const SizedBox(width: 8),
                  _ChromeButton(icon: Icons.dns_rounded, label: _provider.label, onTap: _pickProvider),
                ],
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _ChromeButton extends StatelessWidget {
  const _ChromeButton({required this.icon, required this.onTap, this.label});
  final IconData icon;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Glass(
        radius: 22,
        opacity: 0.12,
        padding: EdgeInsets.symmetric(horizontal: label == null ? 10 : 14, vertical: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 22),
          if (label != null) ...[const SizedBox(width: 6), Text(label!, style: const TextStyle(fontWeight: FontWeight.w600))],
        ]),
      ),
    );
  }
}

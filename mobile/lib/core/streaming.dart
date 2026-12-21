/// Mirrors src/lib/streaming/providers.ts on the website.
class StreamServer {
  const StreamServer(this.id, this.label, this.build);
  final String id;
  final String label;
  final String Function(int tmdbId, String mediaType, int season, int episode) build;
}

final streamProviders = <StreamServer>[
  StreamServer('vidup', 'Vidup', (id, t, s, e) =>
      t == 'movie' ? 'https://vidup.to/movie/$id?autoPlay=true' : 'https://vidup.to/tv/$id/$s/$e?autoPlay=true'),
  StreamServer('videasy', 'Videasy', (id, t, s, e) =>
      t == 'movie' ? 'https://player.videasy.to/movie/$id' : 'https://player.videasy.to/tv/$id/$s/$e'),
  StreamServer('vidlink', 'VidLink', (id, t, s, e) =>
      t == 'movie' ? 'https://vidlink.pro/movie/$id' : 'https://vidlink.pro/tv/$id/$s/$e'),
  StreamServer('vidsrc', 'VidSrc', (id, t, s, e) =>
      t == 'movie' ? 'https://vidsrc.to/embed/movie/$id' : 'https://vidsrc.to/embed/tv/$id/$s/$e'),
  StreamServer('smashystream', 'SmashyStream', (id, t, s, e) =>
      t == 'movie' ? 'https://player.smashy.stream/movie/$id' : 'https://player.smashy.stream/tv/$id?s=$s&e=$e'),
  StreamServer('autoembed', 'AutoEmbed', (id, t, s, e) =>
      t == 'movie' ? 'https://autoembed.co/movie/tmdb/$id' : 'https://autoembed.co/tv/tmdb/$id-$s-$e'),
];

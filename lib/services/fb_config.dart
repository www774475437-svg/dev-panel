/// The public client settings of one app's Firebase project (read from that app's own code at build time).
class FbConfig {
  final String key, project, iosClient;
  const FbConfig({required this.key, required this.project, this.iosClient = ''});
}

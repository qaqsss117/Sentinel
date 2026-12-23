import 'package:fl_clash/xboard/config/utils/config_file_loader.dart';
import 'package:flutter/material.dart';
import '../connection/widgets/style.dart';
import 'discovery_links.dart';

class DiscoveryShortcuts extends StatelessWidget {
  const DiscoveryShortcuts({super.key, this.launcher = launchDiscoveryUrl});

  final DiscoveryUrlLauncher launcher;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Touch(
      onTap: () async {
        final website = await ConfigFileLoaderHelper.getAppWebsite();
        if (context.mounted) {
          await openDiscoveryLink(context, website, launcher: launcher);
        }
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.strings.discoveryWebsite,
                style: p.type(13, bold: true),
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 16, color: p.accent),
          ],
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/xboard/features/connection/widgets/service_page_theme.dart';
import 'package:fl_clash/xboard/features/connection/widgets/style.dart';
import '../models/update_check_state.dart';
import '../services/update_installer.dart';

class UpdateDialog extends ConsumerStatefulWidget {
  final UpdateCheckState state;
  const UpdateDialog({super.key, required this.state});

  @override
  ConsumerState<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<UpdateDialog> {
  final UpdateInstaller _installer = UpdateInstaller();
  bool _isDownloading = false;
  double? _downloadProgress;

  UpdateCheckState get state => widget.state;

  @override
  void dispose() {
    _installer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ServicePageTheme(
      child: Builder(
        builder: (context) {
          final p = context.palette;
          final accent = state.forceUpdate ? VpnPalette.red : p.accent;
          return AlertDialog(
            scrollable: true,
            title: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: p.box(
                    10,
                    fill: state.forceUpdate
                        ? Color(p.dark ? 0xff2e1519 : 0xfffff0f1)
                        : p.tint,
                  ),
                  child: Icon(
                    state.forceUpdate
                        ? Icons.warning_amber_rounded
                        : Icons.system_update,
                    size: 20,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    state.forceUpdate
                        ? appLocalizations.updateCheckForceUpdate(
                            state.latestVersion ?? '',
                          )
                        : appLocalizations.updateCheckNewVersionFound(
                            state.latestVersion ?? '',
                          ),
                    style: p.type(
                      16,
                      bold: true,
                      color: state.forceUpdate ? accent : p.text,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: p.box(12, fill: p.subtle),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: p.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appLocalizations.updateCheckCurrentVersion(
                            state.currentVersion ?? '',
                          ),
                          style: p.type(12, color: p.secondary),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.releaseNotes != null &&
                    state.releaseNotes!.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    appLocalizations.updateCheckReleaseNotes,
                    style: p.type(13, bold: true),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 120),
                    decoration: p.box(12, fill: p.subtle, line: p.border),
                    padding: const EdgeInsets.all(12),
                    child: SingleChildScrollView(
                      child: Text(
                        state.releaseNotes!,
                        style: p.type(
                          12,
                          color: p.secondary,
                        ).copyWith(height: 1.4),
                      ),
                    ),
                  ),
                ],
                if (_isDownloading) ...[
                  const SizedBox(height: 16),
                  LinearProgressIndicator(value: _downloadProgress),
                ],
              ],
            ),
            actions: [
              if (!state.forceUpdate)
                TextButton(
                  onPressed: _isDownloading
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(
                    appLocalizations.updateCheckUpdateLater,
                    style: p.type(13, color: p.secondary),
                  ),
                ),
              FilledButton.icon(
                onPressed: _isDownloading ? null : _handleUpdate,
                icon: _isDownloading
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download, size: 18),
                label: Text(
                  _isDownloading && _downloadProgress != null
                      ? '${(_downloadProgress! * 100).round()}%'
                      : state.forceUpdate
                      ? appLocalizations.updateCheckMustUpdate
                      : appLocalizations.updateCheckUpdateNow,
                ),
                style: state.forceUpdate
                    ? FilledButton.styleFrom(
                        backgroundColor: VpnPalette.red,
                        foregroundColor: Colors.white,
                      )
                    : null,
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleUpdate() async {
    final url = state.updateUrl;
    if (url == null || url.isEmpty) {
      return;
    }

    if (!Platform.isAndroid) {
      await _launchUrl(url);
      if (mounted && !state.forceUpdate) {
        Navigator.of(context).pop();
      }
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = null;
    });
    try {
      await _installer.downloadAndInstall(
        url: url,
        version: state.latestVersion ?? 'latest',
        expectedSha256: state.sha256,
        onProgress: (progress) {
          if (mounted) {
            setState(() => _downloadProgress = progress);
          }
        },
      );
      if (!mounted) {
        return;
      }
      if (state.forceUpdate) {
        setState(() {
          _isDownloading = false;
          _downloadProgress = null;
        });
      } else {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isDownloading = false;
        _downloadProgress = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('下载更新失败: $error')));
    }
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

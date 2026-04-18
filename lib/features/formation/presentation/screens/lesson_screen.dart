import 'dart:async';
import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../shared/models/lesson_model.dart';
import '../../../progress/data/progress_repository.dart';
import '../providers/formation_provider.dart';

/// Écran de lecture d'une leçon : vidéo (chewie), PDF ou texte.
/// [preloadedLesson] peut être passé via GoRouter extra pour éviter un appel API.
class LessonScreen extends ConsumerWidget {
  final int lessonId;
  final LessonModel? preloadedLesson;

  const LessonScreen({super.key, required this.lessonId, this.preloadedLesson});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (preloadedLesson != null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          title: Text(preloadedLesson!.titre, overflow: TextOverflow.ellipsis),
        ),
        body: _LessonContent(lesson: preloadedLesson!),
      );
    }

    final lessonAsync = ref.watch(lessonProvider(lessonId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: lessonAsync.maybeWhen(
          data: (l) => Text(l.titre, overflow: TextOverflow.ellipsis),
          orElse: () => const Text('Leçon'),
        ),
      ),
      body: lessonAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _ErrorView(
          error: e.toString(),
          onRetry: () => ref.invalidate(lessonProvider(lessonId)),
        ),
        data: (lesson) => _LessonContent(lesson: lesson),
      ),
    );
  }
}

// ── Contenu principal ─────────────────────────────────────────────────────────

class _LessonContent extends ConsumerStatefulWidget {
  final LessonModel lesson;

  const _LessonContent({required this.lesson});

  @override
  ConsumerState<_LessonContent> createState() => _LessonContentState();
}

class _LessonContentState extends ConsumerState<_LessonContent> {
  bool _completed = false;
  bool _isMarkingComplete = false;

  Future<void> _markComplete() async {
    if (_completed || _isMarkingComplete) return;
    setState(() => _isMarkingComplete = true);
    try {
      await ref
          .read(progressRepositoryProvider)
          .markLessonComplete(widget.lesson.id);
      if (mounted) setState(() => _completed = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Leçon marquée comme terminée !'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (_) {
      // Silencieux : sera réessayé plus tard
    } finally {
      if (mounted) setState(() => _isMarkingComplete = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _buildContent()),
        _BottomBar(
          completed: _completed,
          isLoading: _isMarkingComplete,
          onMarkComplete: _markComplete,
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (widget.lesson.isVideo) {
      return _VideoPlayer(
        videoUrl: widget.lesson.videoUrl ?? '',
        onPositionSave: (pos) => ref
            .read(progressRepositoryProvider)
            .saveVideoPosition(widget.lesson.id, pos),
      );
    }
    if (widget.lesson.isPdf) {
      return _PdfViewer(pdfUrl: widget.lesson.pdfFile ?? '');
    }
    return _TextContent(content: widget.lesson.textContent ?? '');
  }
}

// ── Barre d'action en bas ─────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final bool completed;
  final bool isLoading;
  final VoidCallback onMarkComplete;

  const _BottomBar({
    required this.completed,
    required this.isLoading,
    required this.onMarkComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: (completed || isLoading) ? null : onMarkComplete,
          icon: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : Icon(completed
                  ? Icons.check_circle
                  : Icons.check_circle_outline),
          label: Text(completed ? 'Leçon terminée' : 'Marquer comme terminée'),
          style: ElevatedButton.styleFrom(
            backgroundColor:
                completed ? AppColors.success : AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor:
                completed ? AppColors.success : AppColors.primary,
            disabledForegroundColor: Colors.white,
            padding:
                const EdgeInsets.symmetric(vertical: AppSpacing.md),
            shape: const RoundedRectangleBorder(
                borderRadius: AppRadius.button),
          ),
        ),
      ),
    );
  }
}

// ── Lecteur vidéo (chewie + video_player) ─────────────────────────────────────

class _VideoPlayer extends StatefulWidget {
  final String videoUrl;
  final void Function(int positionSeconds) onPositionSave;

  const _VideoPlayer({
    required this.videoUrl,
    required this.onPositionSave,
  });

  @override
  State<_VideoPlayer> createState() => _VideoPlayerState();
}

class _VideoPlayerState extends State<_VideoPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  Timer? _positionTimer;
  bool _initialized = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.videoUrl.isNotEmpty) _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      _videoController =
          VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
      await _videoController!.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: false,
        looping: false,
        aspectRatio: 16 / 9,
        allowFullScreen: true,
        allowMuting: true,
        showOptions: false,
        placeholder: Container(color: Colors.black),
      );

      // Sauvegarde la position toutes les 5 secondes pendant la lecture
      _positionTimer =
          Timer.periodic(const Duration(seconds: 5), (_) {
        final pos =
            _videoController?.value.position.inSeconds ?? 0;
        if (pos > 0 &&
            (_videoController?.value.isPlaying ?? false)) {
          widget.onPositionSave(pos);
        }
      });

      if (mounted) setState(() => _initialized = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.videoUrl.isEmpty) {
      return const Center(
          child: Text('Vidéo non disponible.',
              style: TextStyle(color: AppColors.textSecondary)));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.videocam_off_outlined,
                size: 48, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            const Text('Impossible de lire la vidéo.',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    if (!_initialized) {
      return const Center(child: CircularProgressIndicator());
    }
    return Container(
      color: Colors.black,
      child: Center(
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Chewie(controller: _chewieController!),
        ),
      ),
    );
  }
}

// ── Visionneuse PDF (flutter_pdfview) ─────────────────────────────────────────

class _PdfViewer extends StatefulWidget {
  final String pdfUrl;

  const _PdfViewer({required this.pdfUrl});

  @override
  State<_PdfViewer> createState() => _PdfViewerState();
}

class _PdfViewerState extends State<_PdfViewer> {
  String? _localPath;
  bool _isLoading = true;
  String? _error;
  int _totalPages = 0;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.pdfUrl.isNotEmpty) _loadPdf();
  }

  Future<void> _loadPdf() async {
    try {
      final dir = await getTemporaryDirectory();
      final filename = Uri.parse(widget.pdfUrl).pathSegments.last;
      final file = File('${dir.path}/$filename');
      if (!await file.exists()) {
        await Dio().download(widget.pdfUrl, file.path);
      }
      if (mounted) {
        setState(() {
          _localPath = file.path;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pdfUrl.isEmpty) {
      return const Center(
          child: Text('PDF non disponible.',
              style: TextStyle(color: AppColors.textSecondary)));
    }
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: AppSpacing.md),
            Text('Chargement du PDF…',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    if (_error != null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.picture_as_pdf_outlined,
                color: AppColors.error, size: 48),
            SizedBox(height: AppSpacing.md),
            Text('Impossible de charger le PDF.',
                style: TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      );
    }
    return Stack(
      children: [
        PDFView(
          filePath: _localPath!,
          enableSwipe: true,
          swipeHorizontal: false,
          autoSpacing: true,
          pageSnap: true,
          fitPolicy: FitPolicy.BOTH,
          onRender: (pages) =>
              setState(() => _totalPages = pages ?? 0),
          onPageChanged: (page, _) =>
              setState(() => _currentPage = (page ?? 0) + 1),
        ),
        if (_totalPages > 0)
          Positioned(
            bottom: AppSpacing.md,
            right: AppSpacing.md,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: AppRadius.button,
              ),
              child: Text(
                '$_currentPage / $_totalPages',
                style: const TextStyle(
                    color: Colors.white, fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Contenu texte ─────────────────────────────────────────────────────────────

class _TextContent extends StatelessWidget {
  final String content;

  const _TextContent({required this.content});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Text(
        content,
        style: const TextStyle(
          fontSize: 16,
          height: 1.7,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

// ── Vue d'erreur ──────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline,
                size: 48, color: AppColors.error),
            const SizedBox(height: AppSpacing.md),
            Text(error,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}

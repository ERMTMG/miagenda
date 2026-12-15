import 'dart:typed_data';
import 'package:flutter/material.dart';

class AlternativeTaskItem {
  final String id;
  final String title;
  final String? subtitle;
  final String? imageBase64;
  final String? imageUrl;
  final Uint8List? thumbnailBytes;
  final IconData fallbackIcon;
  final Map<String, dynamic> rawData;

  const AlternativeTaskItem({
    required this.id,
    required this.title,
    this.subtitle,
    this.imageBase64,
    this.imageUrl,
    this.thumbnailBytes,
    this.fallbackIcon = Icons.assignment_turned_in_outlined,
    this.rawData = const {},
  });

  static const AlternativeTaskItem exampleTask = AlternativeTaskItem(
    id: 'ejemplo-1',
    title: 'Leer un cuento',
    subtitle: '15 min',
    fallbackIcon: Icons.menu_book_rounded,
  );

  bool get hasSubtitle => subtitle != null && subtitle!.trim().isNotEmpty;

  factory AlternativeTaskItem.fromMap(Map<String, dynamic> map) {
    final String resolvedTitle = (map['title'] ??
        map['name'] ??
        map['taskName'] ??
        map['nombre'] ??
        'Tarea alternativa')
        .toString()
        .trim();

    return AlternativeTaskItem(
      id: (map['id'] ?? map['taskId'] ?? resolvedTitle).toString(),
      title: resolvedTitle.isNotEmpty ? resolvedTitle : 'Tarea alternativa',
      subtitle:
      (map['subtitle'] ?? map['description'] ?? map['duration'])?.toString(),
      imageBase64:
      (map['imageBinary'] ?? map['imgBlob'] ?? map['imageBase64'])
          ?.toString(),
      imageUrl: (map['imageUrl'] ?? map['pictogramUrl'])?.toString(),
      rawData: Map<String, dynamic>.from(map),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      if (subtitle != null) 'subtitle': subtitle,
      if (imageBase64 != null) 'imageBase64': imageBase64,
      if (imageUrl != null) 'imageUrl': imageUrl,
      ...rawData,
    };
  }
}

class AlternativeTaskController extends ChangeNotifier {
  static const int tasksPerPage = 2;

  List<AlternativeTaskItem> _tasks = const <AlternativeTaskItem>[];
  int _currentPage = 0;

  AlternativeTaskController({List<AlternativeTaskItem>? initialTasks}) {
    setTasks(initialTasks);
  }

  List<AlternativeTaskItem> get tasks =>
      List<AlternativeTaskItem>.unmodifiable(_tasks);
  int get currentPage => _currentPage;
  int get pageNumber => _currentPage + 1;

  int get totalPages {
    if (_tasks.isEmpty) return 1;
    return ((_tasks.length + tasksPerPage - 1) ~/ tasksPerPage).clamp(1, 999);
  }

  bool get canGoPrevious => _currentPage > 0;
  bool get canGoNext => _currentPage < totalPages - 1;

  List<AlternativeTaskItem> get currentPageTasks {
    final int start = _currentPage * tasksPerPage;
    if (start >= _tasks.length) return const <AlternativeTaskItem>[];
    final int end = (start + tasksPerPage).clamp(0, _tasks.length);
    return _tasks.sublist(start, end);
  }

  AlternativeTaskItem? taskAtSlot(int slotIndex) {
    final List<AlternativeTaskItem> pageItems = currentPageTasks;
    if (slotIndex < 0 || slotIndex >= pageItems.length) return null;
    return pageItems[slotIndex];
  }

  void setTasks(List<AlternativeTaskItem>? newTasks, {bool notify = false}) {
    if (newTasks == null) {
      _tasks = <AlternativeTaskItem>[AlternativeTaskItem.exampleTask];
    } else {
      _tasks = List<AlternativeTaskItem>.from(newTasks);
    }

    final int maxPage = totalPages - 1;
    if (_currentPage > maxPage) {
      _currentPage = maxPage < 0 ? 0 : maxPage;
    }

    if (notify) notifyListeners();
  }

  void previousPage() {
    if (!canGoPrevious) return;
    _currentPage--;
    notifyListeners();
  }

  void nextPage() {
    if (!canGoNext) return;
    _currentPage++;
    notifyListeners();
  }

  void selectTask(
      BuildContext context,
      AlternativeTaskItem task, {
        ValueChanged<AlternativeTaskItem>? onTaskSelected,
      }) {
    if (onTaskSelected != null) {
      onTaskSelected(task);
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(task);
    }
  }
}
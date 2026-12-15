import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

class ConvertTool {
  final String id;
  final String title;
  final String description;
  final List<String> formats;
  final String accept;
  final IconData icon;
  final Color accentColor;
  final bool multi;
  final bool supportsCompression;
  final bool supportsCamera;
  final bool isAvailable;
  final String? availabilityNote;

  const ConvertTool({
    required this.id,
    required this.title,
    required this.description,
    required this.formats,
    required this.accept,
    required this.icon,
    required this.accentColor,
    this.multi = false,
    this.supportsCompression = false,
    this.supportsCamera = false,
    this.isAvailable = true,
    this.availabilityNote,
  });

  static const _all = [
    ConvertTool(
      id: 'pdf-to-image',
      title: 'PDF -> Image',
      description:
          'Render each page into export-ready PNG, JPG, or WEBP images.',
      formats: ['PNG', 'JPG', 'WEBP'],
      accept: 'pdf',
      icon: Icons.image_outlined,
      accentColor: Color(0xFF7C3AED),
      supportsCompression: true,
    ),
    ConvertTool(
      id: 'image-to-pdf',
      title: 'Images -> PDF',
      description:
          'Combine photos into one PDF and squeeze the output toward a target size.',
      formats: ['PDF'],
      accept: 'jpg,jpeg,png,webp',
      icon: Icons.photo_library_outlined,
      accentColor: Color(0xFFDB2777),
      multi: true,
      supportsCompression: true,
      supportsCamera: true,
    ),
    ConvertTool(
      id: 'pdf-docx',
      title: 'PDF <-> DOCX',
      description:
          'Extract text from PDFs into DOCX files or turn DOCX text into a clean PDF.',
      formats: ['DOCX', 'PDF'],
      accept: 'pdf,docx',
      icon: Icons.article_outlined,
      accentColor: Color(0xFF2563EB),
    ),
    ConvertTool(
      id: 'epub-pdf',
      title: 'EPUB <-> PDF',
      description:
          'Flatten EPUB chapters into a printable PDF or publish PDF text as EPUB.',
      formats: ['PDF', 'EPUB'],
      accept: 'epub,pdf',
      icon: Icons.menu_book_outlined,
      accentColor: Color(0xFFF59E0B),
    ),
    ConvertTool(
      id: 'merge-pdf',
      title: 'Merge PDFs',
      description: 'Combine multiple PDF files into a single document.',
      formats: ['PDF'],
      accept: 'pdf',
      icon: Icons.merge_type_outlined,
      accentColor: Color(0xFF10B981),
      multi: true,
    ),
    ConvertTool(
      id: 'heic-jpg',
      title: 'HEIC → JPG',
      description: 'Convert Apple\'s HEIC photos to standard JPG format.',
      formats: ['JPG'],
      accept: 'heic,jpg,jpeg',
      icon: Icons.photo_outlined,
      accentColor: Color(0xFFEC4899),
      multi: true,
    ),
    ConvertTool(
      id: 'ocr-extract',
      title: 'Image → Text',
      description: 'Extract readable text from images using ML OCR.',
      formats: ['TXT'],
      accept: 'jpg,jpeg,png,webp',
      icon: Icons.document_scanner_outlined,
      accentColor: Color(0xFF14B8A6),
      multi: true,
    ),
  ];

  static List<ConvertTool> get all => _all.map((t) {
    if (t.id == 'ocr-extract' && kIsWeb) {
      return ConvertTool(
        id: t.id,
        title: t.title,
        description: t.description,
        formats: t.formats,
        accept: t.accept,
        icon: t.icon,
        accentColor: t.accentColor,
        multi: t.multi,
        supportsCompression: t.supportsCompression,
        supportsCamera: t.supportsCamera,
        isAvailable: true,
        availabilityNote: 'Uses cloud OCR fallback on web.',
      );
    }
    return t;
  }).toList();
}

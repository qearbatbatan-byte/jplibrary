import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? initializationError;

  try {
    await dotenv.load(fileName: '.env');
    await Firebase.initializeApp(options: FirebaseEnv.options);
  } catch (error) {
    initializationError = error.toString();
  }

  runApp(BookLibraryApp(initializationError: initializationError));
}

class BookLibraryApp extends StatelessWidget {
  const BookLibraryApp({super.key, this.initializationError});

  final String? initializationError;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0B5D5B),
    ).copyWith(
      secondary: const Color(0xFFE3B23C),
    );

    return MaterialApp(
      title: 'JP Library',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F7F4),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFFD9E2DD)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF0B5D5B), width: 1.4),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        useMaterial3: true,
      ),
      home: initializationError == null
          ? const SplashScreen()
          : StartupErrorScreen(message: initializationError!),
    );
  }
}

class FirebaseEnv {
  static FirebaseOptions get options => FirebaseOptions(
        apiKey: _env('FIREBASE_API_KEY'),
        appId: _env('FIREBASE_APP_ID'),
        messagingSenderId: _env('FIREBASE_MESSAGING_SENDER_ID'),
        projectId: _env('FIREBASE_PROJECT_ID'),
        storageBucket: _env('FIREBASE_STORAGE_BUCKET'),
        authDomain: kIsWeb ? _env('FIREBASE_AUTH_DOMAIN') : null,
        measurementId: kIsWeb ? _env('FIREBASE_MEASUREMENT_ID') : null,
      );

  static String _env(String key) {
    final value = dotenv.env[key];
    if (value == null || value.isEmpty) {
      throw StateError('Missing environment value for $key');
    }

    return value;
  }
}

class Book {
  const Book({
    required this.bookId,
    required this.bookName,
    required this.author,
    required this.publisher,
    required this.datePublished,
  });

  final String bookId;
  final String bookName;
  final String author;
  final String publisher;
  final String datePublished;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'bookId': bookId,
      'bookName': bookName,
      'author': author,
      'publisher': publisher,
      'datePublished': datePublished,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory Book.fromDocument(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? <String, dynamic>{};
    return Book(
      bookId: (data['bookId'] ?? document.id).toString(),
      bookName: (data['bookName'] ?? '').toString(),
      author: (data['author'] ?? '').toString(),
      publisher: (data['publisher'] ?? '').toString(),
      datePublished: (data['datePublished'] ?? '').toString(),
    );
  }
}

class BookRepository {
  BookRepository._();

  static final CollectionReference<Map<String, dynamic>> _books =
      FirebaseFirestore.instance.collection('books');

  static Future<void> addBook(Book book) {
    return _books.doc(book.bookId).set(book.toMap());
  }

  static Stream<List<Book>> watchBooks() {
    return _books.snapshots().map((snapshot) {
      final docs = snapshot.docs.toList()
        ..sort((a, b) {
          final aName = (a.data()['bookName'] ?? '').toString();
          final bName = (b.data()['bookName'] ?? '').toString();
          return aName.toLowerCase().compareTo(bName.toLowerCase());
        });

      return docs.map(Book.fromDocument).toList();
    });
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 3), () {
      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MenuScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF0B5D5B), Color(0xFF16807A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.local_library_rounded,
                size: 82,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'JP Library',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Store and retrieve book details with Firestore',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white70,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('JP Library'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 18,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: <Widget>[
                    const Icon(
                      Icons.menu_book_rounded,
                      size: 68,
                      color: Color(0xFF0B5D5B),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Book Management Menu',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add new book records or retrieve everything stored in Cloud Firestore.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF5A6661),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AddBookScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add_circle_outline_rounded),
                label: const Text('Add Book'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const RetrieveBooksScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.library_books_outlined),
                label: const Text('Retrieve Books'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  side: const BorderSide(color: Color(0xFF0B5D5B)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class AddBookScreen extends StatefulWidget {
  const AddBookScreen({super.key});

  @override
  State<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<AddBookScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _bookIdController = TextEditingController();
  final TextEditingController _bookNameController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();
  final TextEditingController _publisherController = TextEditingController();
  final TextEditingController _datePublishedController = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _bookIdController.dispose();
    _bookNameController.dispose();
    _authorController.dispose();
    _publisherController.dispose();
    _datePublishedController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      initialDate: DateTime.now(),
    );

    if (selectedDate == null) {
      return;
    }

    final month = selectedDate.month.toString().padLeft(2, '0');
    final day = selectedDate.day.toString().padLeft(2, '0');
    _datePublishedController.text = '${selectedDate.year}-$month-$day';
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final book = Book(
      bookId: _bookIdController.text.trim(),
      bookName: _bookNameController.text.trim(),
      author: _authorController.text.trim(),
      publisher: _publisherController.text.trim(),
      datePublished: _datePublishedController.text.trim(),
    );

    try {
      await BookRepository.addBook(book);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Book saved successfully.')),
      );
      _formKey.currentState?.reset();
      _bookIdController.clear();
      _bookNameController.clear();
      _authorController.clear();
      _publisherController.clear();
      _datePublishedController.clear();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save book: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Book')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              _BookTextField(
                controller: _bookIdController,
                label: 'Book ID',
                icon: Icons.badge_outlined,
              ),
              const SizedBox(height: 16),
              _BookTextField(
                controller: _bookNameController,
                label: 'Book Name',
                icon: Icons.book_outlined,
              ),
              const SizedBox(height: 16),
              _BookTextField(
                controller: _authorController,
                label: 'Author',
                icon: Icons.person_outline_rounded,
              ),
              const SizedBox(height: 16),
              _BookTextField(
                controller: _publisherController,
                label: 'Publisher',
                icon: Icons.business_outlined,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _datePublishedController,
                readOnly: true,
                onTap: _pickDate,
                decoration: const InputDecoration(
                  labelText: 'Date Published',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
                validator: _requiredField,
              ),
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : const Text('Submit'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    return null;
  }
}

class _BookTextField extends StatelessWidget {
  const _BookTextField({
    required this.controller,
    required this.label,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      validator: (String? value) {
        if (value == null || value.trim().isEmpty) {
          return '$label is required';
        }

        return null;
      },
    );
  }
}

class RetrieveBooksScreen extends StatelessWidget {
  const RetrieveBooksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Retrieve Books')),
      body: StreamBuilder<List<Book>>(
        stream: BookRepository.watchBooks(),
        builder: (BuildContext context, AsyncSnapshot<List<Book>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Unable to load books.\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final books = snapshot.data ?? <Book>[];
          if (books.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No books found in Firestore yet.\nAdd a record from the menu screen.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int index) {
              final book = books[index];
              return Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFDCE6E1)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        book.bookName,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 12),
                      _BookDetailRow(label: 'Book ID', value: book.bookId),
                      _BookDetailRow(label: 'Author', value: book.author),
                      _BookDetailRow(label: 'Publisher', value: book.publisher),
                      _BookDetailRow(
                        label: 'Date Published',
                        value: book.datePublished,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _BookDetailRow extends StatelessWidget {
  const _BookDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: const Color(0xFF39433F),
              ),
          children: <InlineSpan>[
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.error_outline_rounded,
                size: 72,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(
                'Firebase could not be initialized.',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

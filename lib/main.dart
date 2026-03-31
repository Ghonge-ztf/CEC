import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'models/contact.dart';
import 'helpers/database_halper.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'agenda de Contactos',
      theme: ThemeData(primaryColor: Colors.blue, useMaterial3: true),
      home: const HomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomepageState();
}

class _HomepageState extends State<HomePage> {
  List<Contacto> _contacto = [];

  @override
  void initState() {
    super.initState();
    _cargarContactos();
  }

  Future<void> _cargarContactos() async {
    final contactos = await DatabaseHelper.instance.queryAllContactos();
    setState(() {
      _contacto = contactos;
    });
  }

  Future<void> _borrarContacto(int id) async {
    await DatabaseHelper.instance.delete(id);
    await _cargarContactos();

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Contenido eliminado')));
  }

  void _editarContacto(Contacto contacto) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ContactoFormPage(contacto: contacto),
      ),
    ).then((_) => _cargarContactos());
  }

  Widget _buildAvatar(Contacto contacto) {
    if (contacto.avatarPath != null && contacto.avatarPath!.isNotEmpty) {
      final file = File(contacto.avatarPath!);
      if (file.existsSync()) {
        return CircleAvatar(
          radius: 24,
          backgroundImage: FileImage(file),
        );
      }
    }
    return const CircleAvatar(
      radius: 24,
      child: Icon(Icons.person, size: 28),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Agenda de Contactos')),
      body: _contacto.isEmpty
          ? const Center(child: Text('No hay contactos'))
          : ListView.builder(
              itemCount: _contacto.length,
              itemBuilder: (context, index) {
                final contacto = _contacto[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: ListTile(
                    leading: _buildAvatar(contacto),
                    title: Text(contacto.nombre),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < contacto.telefonos.length; i++)
                          Text('Teléfono ${i + 1}: ${contacto.telefonos[i]}'),
                        for (var i = 0; i < contacto.emails.length; i++)
                          Text('Email ${i + 1}: ${contacto.emails[i]}'),
                        if (contacto.empresa?.isNotEmpty ?? false)
                          Text('Empresa: ${contacto.empresa}'),
                        if (contacto.direccion?.isNotEmpty ?? false)
                          Text('Dirección: ${contacto.direccion}'),
                        if (contacto.fechaNacimiento?.isNotEmpty ?? false)
                          Text('Fecha de nacimiento (notificación): ${contacto.fechaNacimiento}'),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _borrarContacto(contacto.id!),
                    ),
                    onTap: () => _editarContacto(contacto),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ContactoFormPage()),
          ).then((_) => _cargarContactos());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ContactoFormPage extends StatefulWidget {
  final Contacto? contacto;

  const ContactoFormPage({super.key, this.contacto});

  @override
  State<ContactoFormPage> createState() => _ContactoFormPageState();
}

class _ContactoFormPageState extends State<ContactoFormPage> {
  final TextEditingController _nombreController = TextEditingController();
  final List<TextEditingController> _telefonoControllers = [];
  final List<TextEditingController> _emailControllers = [];
  final TextEditingController _empresaController = TextEditingController();
  final TextEditingController _direccionController = TextEditingController();
  final TextEditingController _fechaNacimientoController = TextEditingController();
  DateTime? _fechaNacimiento;
  String? _avatarPath;
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final contacto = widget.contacto;
    if (contacto != null) {
      _avatarPath = contacto.avatarPath;
      _fechaNacimiento = _parseFecha(contacto.fechaNacimiento);
      _fechaNacimientoController.text = contacto.fechaNacimiento ?? '';
      for (final telefono in contacto.telefonos.take(3)) {
        _telefonoControllers.add(TextEditingController(text: telefono));
      }
      for (final email in contacto.emails.take(3)) {
        _emailControllers.add(TextEditingController(text: email));
      }
      _nombreController.text = contacto.nombre;
      if (contacto.empresa != null) {
        _empresaController.text = contacto.empresa!;
      }
      if (contacto.direccion != null) {
        _direccionController.text = contacto.direccion!;
      }
    }
    if (_telefonoControllers.isEmpty) {
      _telefonoControllers.add(TextEditingController());
    }
    if (_emailControllers.isEmpty) {
      _emailControllers.add(TextEditingController());
    }
  }

  DateTime? _parseFecha(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split('/');
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  @override
  void dispose() {
    _nombreController.dispose();
    for (final controller in _telefonoControllers) {
      controller.dispose();
    }
    for (final controller in _emailControllers) {
      controller.dispose();
    }
    _empresaController.dispose();
    _direccionController.dispose();
    _fechaNacimientoController.dispose();
    super.dispose();
  }

  void _showLimitSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _addTelefonoField() {
    if (_telefonoControllers.length >= 3) {
      _showLimitSnackBar('Límite de teléfonos registrados');
      return;
    }
    setState(() {
      _telefonoControllers.add(TextEditingController());
    });
  }

  void _addEmailField() {
    if (_emailControllers.length >= 3) {
      _showLimitSnackBar('Límite de emails registrados');
      return;
    }
    setState(() {
      _emailControllers.add(TextEditingController());
    });
  }

  Future<void> _seleccionarImagen() async {
    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (picked != null) {
      setState(() {
        _avatarPath = picked.path;
      });
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  Future<void> _seleccionarFechaNacimiento() async {
    final DateTime now = DateTime.now();
    final DateTime initialDate = _fechaNacimiento ?? now;
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _fechaNacimiento = picked;
        _fechaNacimientoController.text = _formatDate(picked);
      });
    }
  }

  Future<void> _guardarContacto() async {
    if (_formKey.currentState!.validate()) {
      final telefonos = _telefonoControllers
          .map((controller) => controller.text.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      final emails = _emailControllers
          .map((controller) => controller.text.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      final nuevoContacto = Contacto(
        id: widget.contacto?.id,
        nombre: _nombreController.text.trim(),
        telefonos: telefonos,
        emails: emails,
        avatarPath: _avatarPath,
        empresa: _empresaController.text.trim().isEmpty ? null : _empresaController.text.trim(),
        direccion:
            _direccionController.text.trim().isEmpty ? null : _direccionController.text.trim(),
        fechaNacimiento:
            _fechaNacimientoController.text.isEmpty ? null : _fechaNacimientoController.text,
      );
      if (widget.contacto == null) {
        await DatabaseHelper.instance.insertContacto(nuevoContacto);
      } else {
        await DatabaseHelper.instance.update(nuevoContacto);
      }
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.contacto != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Editar Contacto' : 'Agregar Contacto')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundImage: (_avatarPath != null && _avatarPath!.isNotEmpty)
                        ? FileImage(File(_avatarPath!))
                        : null,
                    child: (_avatarPath == null || _avatarPath!.isEmpty)
                        ? const Icon(Icons.person, size: 32)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _seleccionarImagen,
                      icon: const Icon(Icons.photo),
                      label: Text(isEditing ? 'Cambiar imagen' : 'Agregar imagen'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(labelText: 'Nombre'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Por favor ingresa un nombre';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Column(
                children: [
                  for (var i = 0; i < _telefonoControllers.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _telefonoControllers[i],
                              decoration: InputDecoration(
                                labelText: i == 0 ? 'Teléfono' : 'Teléfono ${i + 1}',
                              ),
                              keyboardType: TextInputType.phone,
                              validator: i == 0
                                  ? (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return 'Por favor ingresa un número de teléfono';
                                      }
                                      return null;
                                    }
                                  : null,
                            ),
                          ),
                          if (i == 0)
                            IconButton(
                              icon: const Icon(Icons.add),
                              tooltip: 'Agregar teléfono',
                              onPressed: _addTelefonoField,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Column(
                children: [
                  for (var i = 0; i < _emailControllers.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _emailControllers[i],
                              decoration: InputDecoration(
                                labelText: i == 0 ? 'Email' : 'Email ${i + 1}',
                              ),
                              keyboardType: TextInputType.emailAddress,
                            ),
                          ),
                          if (i == 0)
                            IconButton(
                              icon: const Icon(Icons.add),
                              tooltip: 'Agregar email',
                              onPressed: _addEmailField,
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _empresaController,
                decoration: const InputDecoration(labelText: 'Empresa'),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _direccionController,
                decoration: const InputDecoration(labelText: 'Dirección'),
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _fechaNacimientoController,
                decoration: const InputDecoration(
                  labelText: 'Fecha de nacimiento',
                  suffixIcon: Icon(Icons.calendar_month),
                ),
                readOnly: true,
                onTap: _seleccionarFechaNacimiento,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _guardarContacto,
                  child: Text(isEditing ? 'Actualizar' : 'Guardar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


// class MainApp extends StatelessWidget {
//   const MainApp({super.key});

  // @override
  // Widget build(BuildContext context) {
  //   return const MaterialApp(
  //     home: Scaffold(
  //       body: Center(
  //         child: Text('Hello World!'),
  //       ),
  //     ),
  //   );
  // }

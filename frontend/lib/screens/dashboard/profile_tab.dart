import 'dart:convert';
import 'dart:io'; // Para File de imagen
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart'; // Para seleccionar imagen
import 'package:plantiq/generated/l10n.dart'; // Importar para localización
import 'package:http_parser/http_parser.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';



class Finca {
  final String nombre;
  final String direccion;
  final String presentacion;
  final String zonas;

  Finca({
    required this.nombre,
    required this.direccion,
    required this.presentacion,
    required this.zonas,
  });

  factory Finca.fromJson(Map<String, dynamic> json) {
    return Finca(
      nombre: json['nombre'] ?? '',
      direccion: json['direccion'] ?? '',
      presentacion: json['presentacion'] ?? '',
      zonas: json['zonas'] ?? '',
    );
  }
}

class User {
  final String firstName;
  final String lastName;
  final String telefono;
  final String email;
  final String? avatarUrl; // Nueva propiedad para URL de avatar (del backend)

  User({
    required this.firstName,
    required this.lastName,
    required this.telefono,
    required this.email,
    this.avatarUrl,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      telefono: json['telefono'] ?? '',
      email: json['email'] ?? '',
      avatarUrl: json['avatar_url'], // Asumiendo que el backend retorna 'avatar_url'
    );
  }
}

class ApiService {
  static const String baseUrl = 'http://localhost:8000';

  static Future<User> getCurrentUser ([String? token]) async {
    final headers = <String, String>{"Content-Type": "application/json"};

    if (token != null && token.isNotEmpty) {
      headers["Authorization"] = "Bearer $token";
    }

    final response = await http.get(
      Uri.parse('$baseUrl/api/usuario-actual1/'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return User.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Error al cargar datos del usuario');
    }
  }

  // Modifica el método getInfoFinca existente (reemplaza el tuyo):
  static Future<Finca> getInfoFinca() async {
    final response = await http.get(Uri.parse('$baseUrl/api/infoFinca/'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Verificar si los datos están vacíos o indican que no existe
      if (data.isEmpty || (data['nombre']?.toString().isEmpty ?? true)) {
        throw Exception(
          'NoFincaData',
        ); // Excepción específica para mostrar formulario
      }
      return Finca.fromJson(data);
    } else if (response.statusCode == 404) {
      // Asumiendo que 404 indica "no existe"
      throw Exception('NoFincaData');
    } else {
      throw Exception('Error al cargar datos de la finca');
    }
  }

  // Añade este nuevo método al final de la clase ApiService:
  static Future<void> createFinca({
    required String nombre,
    required String direccion,
    required String presentacion,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/api/infoFinca/',
      ), // Ajusta el endpoint si es necesario
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'nombre': nombre,
        'direccion': direccion,
        'presentacion': presentacion,
        'zonas': '', // Vacío por default (puedes ajustarlo)
      }),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception('Error al crear finca: ${response.body}');
    }
  }

  // Nuevo método: Subir avatar del usuario (multipart/form-data)
  static Future<String> updateAvatar(File imageFile, [String? token]) async {
    final headers = <String, String>{};
    if (token != null && token.isNotEmpty) {
      headers["Authorization"] = "Bearer $token";
    }

    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/api/update-avatar/'),
    );
    request.headers.addAll(headers);

    // Detectar MIME tipo básico con http_parser para poner contentType
    final mimeType =
        'image/jpeg'; // Puedes mejorar detectando con paquete mime si quieres
    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        contentType: MediaType.parse(mimeType),
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['avatar_url'] ?? '';
    } else {
      throw Exception(
        'Error al subir avatar: ${response.statusCode} - ${response.body}',
      );
    }
  }
}

class ProfileTab extends StatefulWidget {
  final String? token;
  const ProfileTab({super.key, this.token});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  File? _selectedImage; // Imagen seleccionada temporalmente (antes de subir)
  final ImagePicker _picker = ImagePicker();
  late Future<Finca> _fincaFuture;
  final TextEditingController _nombreFincaController = TextEditingController();
  final TextEditingController _direccionFincaController = TextEditingController();
  final TextEditingController _presentacionFincaController = TextEditingController();

  // Método para seleccionar imagen y subirla al backend
  Future<void> _pickAndUploadImage() async {
    // Opciones: galería por default; cambia a ImageSource.camera si quieres cámara
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path); // Muestra preview inmediatamente
      });

      try {
        // Subir al backend
        await ApiService.updateAvatar(_selectedImage!, widget.token);
        
        // Mostrar éxito y limpiar preview (la imagen ahora viene del backend al recargar)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).msgFotoPerfilOk)));


        setState(() {
          _selectedImage = null; // Limpia preview
        });

        // Opcional: Recargar el FutureBuilder para actualizar avatarUrl desde backend
        // Para esto, puedes usar un GlobalKey o rebuild el widget padre
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al subir la foto: $e')),
        );
        setState(() {
          _selectedImage = null; // Revertir preview si falla
        });
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _fincaFuture =
        _loadFinca(); // Inicializa el Future para cargar datos de finca
  }

  Future<Finca> _loadFinca() async {
    return await ApiService.getInfoFinca();
  }

  Future<void> _guardarFinca() async {
    final loc = AppLocalizations.of(context);

    String nombre = _nombreFincaController.text.trim();
    String direccion = _direccionFincaController.text.trim();
    String presentacion = _presentacionFincaController.text.trim();

    // Validación básica (inspirada en SystemTap)
    if (nombre.isEmpty || direccion.isEmpty || presentacion.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loc.msgCamposObligatorios ?? 'Todos los campos son obligatorios',
          ),
        ),
      );
      return;
    }

    try {
      await ApiService.createFinca(
        nombre: nombre,
        direccion: direccion,
        presentacion: presentacion,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).msgFincaGuardada),
        ),
      );


      setState(() {
        _fincaFuture = _loadFinca(); // Recarga para mostrar la info guardada
      });

      // Limpia los campos
      _nombreFincaController.clear();
      _direccionFincaController.clear();
      _presentacionFincaController.clear();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al guardar: $e')));
    }
  }

  Widget _buildFincaFormContainer() {
  final colors = Theme.of(context).colorScheme;
  final loc = AppLocalizations.of(context);

  return Container(
    padding: const EdgeInsets.all(25),
    margin: const EdgeInsets.only(bottom: 20),
    width: double.infinity,
    decoration: BoxDecoration(
      color: colors.primary,
      borderRadius: BorderRadius.circular(15),
      boxShadow: [
        BoxShadow(
          color: Colors.black,
          blurRadius: 10,
          spreadRadius: 2,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: SingleChildScrollView(  // 🔹 CAMBIO: Envuelve todo el contenido para permitir scroll vertical
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Título con ícono (similar al original)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.onBackground,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 6,
                      offset: const Offset(2, 4),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.maps_home_work_sharp,
                  color: colors.onPrimary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 15),
              Flexible(
                child: Text(
                  loc.infoFinca,
                  style: TextStyle(
                    color: colors.tertiary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),

          // Campo nombre (estilo SystemTap)
          TextField(
            controller: _nombreFincaController,
            style: TextStyle(
              color: colors.onSecondary,
              fontWeight: FontWeight.normal,
              fontSize: 16,
            ),
            cursorColor: colors.onSecondary,
            decoration: InputDecoration(
              labelText: loc.labelNombreFinca,
              labelStyle: TextStyle(
                color: colors.onSecondary,
                fontWeight: FontWeight.normal,
                fontSize: 16,
              ),
              prefixIcon: Icon(Icons.home, color: colors.onSecondary, size: 20),
              filled: true,
              fillColor: colors.tertiary,
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.onPrimary),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.secondary, width: 1),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Campo dirección (estilo SystemTap)
          TextField(
            controller: _direccionFincaController,
            style: TextStyle(
              color: colors.onSecondary,
              fontWeight: FontWeight.normal,
              fontSize: 16,
            ),
            cursorColor: colors.onSecondary,
            decoration: InputDecoration(
              labelText: loc.labelDireccionFinca,
              labelStyle: TextStyle(
                color: colors.onSecondary,
                fontWeight: FontWeight.normal,
                fontSize: 16,
              ),
              prefixIcon: Icon(
                Icons.location_on,
                color: colors.onSecondary,
                size: 20,
              ),
              filled: true,
              fillColor: colors.tertiary,
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.onPrimary),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.secondary, width: 1),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Campo presentación (multilínea, estilo SystemTap)
          TextField(
            controller: _presentacionFincaController,
            style: TextStyle(
              color: colors.onSecondary,
              fontWeight: FontWeight.normal,
              fontSize: 16,
            ),
            cursorColor: colors.onSecondary,
            maxLines: 3, // Para texto más largo
            decoration: InputDecoration(
              labelText: loc.labelPresentacionFinca,
              labelStyle: TextStyle(
                color: colors.onSecondary,
                fontWeight: FontWeight.normal,
                fontSize: 16,
              ),
              prefixIcon: Icon(
                Icons.info_outline,
                color: colors.onSecondary,
                size: 20,
              ),
              filled: true,
              fillColor: colors.tertiary,
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.onPrimary),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: colors.secondary, width: 1),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Botón guardar (estilo SystemTap)
          Center(
            child: ElevatedButton(
              onPressed: _guardarFinca,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.onBackground,
                foregroundColor: colors.onPrimary,
                minimumSize: const Size(200, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 3,
              ),
              child: Text(
                'Guardar',
                style: TextStyle(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  @override
  void dispose() {
    _nombreFincaController.dispose();
    _direccionFincaController.dispose();
    _presentacionFincaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final loc = AppLocalizations.of(context); // Obtener localización sin !

    return FutureBuilder<User>(
      future: ApiService.getCurrentUser (widget.token),
      builder: (context, userSnapshot) {
        Widget userInfoSection;
        if (userSnapshot.connectionState == ConnectionState.waiting) {
          userInfoSection = const Center(child: CircularProgressIndicator());
        } else if (userSnapshot.hasError) {
          userInfoSection = Center(
            child: Text(loc.errorUsuario(userSnapshot.error.toString())),
          );
        } else if (!userSnapshot.hasData) {
          userInfoSection = Center(child: Text(loc.noUsuario));
        } else {
          User user = userSnapshot.data!;
          
          // Determinar qué imagen mostrar
          ImageProvider avatarImage = const AssetImage('assets/icon/profile.png'); // Default
          if (_selectedImage != null) {
            avatarImage = FileImage(_selectedImage!); // Preview de selección
          } else if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
            avatarImage = NetworkImage(user.avatarUrl!); // Imagen del backend
          }

          userInfoSection = Column(
            children: [
              // Avatar con botón de editar superpuesto
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  CircleAvatar(
                    radius: 110,
                    backgroundColor: colors.surface,
                    backgroundImage: avatarImage,
                  ),
                  // Botón flotante para cambiar foto
                  Positioned(
                    bottom: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: _pickAndUploadImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.primary, // Usa color del tema
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.edit,
                          color: colors.onPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                loc.labelNombre,
                style: TextStyle(
                  color: colors.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                user.firstName,
                style: TextStyle(color: colors.onPrimary, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Text(
                loc.labelApellido,
                style: TextStyle(
                  color: colors.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                user.lastName,
                style: TextStyle(color: colors.onPrimary, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Text(
                loc.labelTelefono,
                style: TextStyle(
                  color: colors.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                user.telefono,
                style: TextStyle(color: colors.onPrimary, fontSize: 14),
              ),
              const SizedBox(height: 10),
              Text(
                loc.labelCorreo,
                style: TextStyle(
                  color: colors.tertiary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
              Text(
                user.email,
                style: TextStyle(color: colors.onPrimary, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          );
        }

        return FutureBuilder<Finca>(
          future:
              _fincaFuture, // Cambio: Usa la variable para poder recargarla después de guardar
          builder: (context, fincaSnapshot) {
            if (fincaSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (fincaSnapshot.hasError) {
              // Verifica si es el error específico para mostrar formulario (no hay datos de finca)
              if (fincaSnapshot.error.toString().contains('NoFincaData')) {
                // Muestra el formulario en lugar del error
                return Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Columna principal (izquierda) con FORMULARIO en lugar de info
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            // FORMULARIO (reemplaza el contenedor de info original)
                            Expanded(
                              flex: 1,
                              child:
                                  _buildFincaFormContainer(), // ¡Aquí va el formulario que añadiste!
                            ),

                            // Sección de mapa (igual que original, sin cambios)
                            Expanded(
                              flex: 1,
                              child: Container(
                                padding: const EdgeInsets.all(20),
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  borderRadius: BorderRadius.circular(15),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black,
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        loc.labelUbicacionFinca,
                                        style: TextStyle(
                                          color: colors.tertiary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 17,
                                        ),
                                      ),
                                      const SizedBox(height: 15),
                                      Center(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: colors.surface,
                                            borderRadius: BorderRadius.circular(
                                              15,
                                            ),
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              15,
                                            ),
                                            child: Image.asset(
                                              'assets/icon/finca.png',
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              height: 220,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 60),

                      // Columna lateral derecha con datos del usuario (igual que original)
                      Center(
                        child: Expanded(
                          flex: 2,
                          child: Container(
                            padding: const EdgeInsets.all(70),
                            decoration: BoxDecoration(
                              color: colors.primary,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black,
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: ScrollConfiguration(
                              behavior: ScrollConfiguration.of(context)
                                  .copyWith(
                                    scrollbars:
                                        false, // Oculta la barra de scroll
                                  ),
                              child: SingleChildScrollView(
                                child: userInfoSection,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 20),
                    ],
                  ),
                );
              } else {
                // Error real (no relacionado con "no datos"), igual que original
                return Center(
                  child: Text(loc.errorFinca(fincaSnapshot.error.toString())),
                );
              }
            } else if (!fincaSnapshot.hasData) {
              // Fallback: Si no hay datos, muestra el formulario (igual que el caso de error 'NoFincaData')
              return Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Columna principal (izquierda) con FORMULARIO
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          Expanded(flex: 1, child: _buildFincaFormContainer()),
                          // Sección de mapa (igual que arriba)
                          Expanded(
                            flex: 1,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black,
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loc.labelUbicacionFinca,
                                      style: TextStyle(
                                        color: colors.tertiary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    Center(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          child: Image.asset(
                                            'assets/icon/finca.png',
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: 220,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 60),

                    // Columna lateral derecha (igual que arriba)
                    Center(
                      child: Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(70),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black,
                                blurRadius: 10,
                                spreadRadius: 2,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(
                              context,
                            ).copyWith(scrollbars: false),
                            child: SingleChildScrollView(
                              child: userInfoSection,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 20),
                  ],
                ),
              );
            } else {
              // CASO NORMAL: Hay datos, muestra la info original (TU CÓDIGO ORIGINAL COMPLETO)
              Finca finca = fincaSnapshot.data!;
              return Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Columna principal (izquierda) con datos de finca
                    Expanded(
                      flex: 3,
                      child: Column(
                        children: [
                          // Información de la finca con datos dinámicos (TU CÓDIGO ORIGINAL)
                          Expanded(
                            flex: 1,
                            child: Container(
                              padding: const EdgeInsets.all(25),
                              margin: const EdgeInsets.only(bottom: 20),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black,
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        // 🔹 Contenedor circular con el ícono
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: colors.onBackground,
                                            shape: BoxShape.circle,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withOpacity(
                                                  0.2,
                                                ),
                                                blurRadius: 6,
                                                offset: const Offset(2, 4),
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            Icons.maps_home_work_sharp,
                                            color: colors.onPrimary,
                                            size: 20,
                                          ),
                                        ),

                                        const SizedBox(width: 15),

                                        // 🔹 Título al lado (ahora Flexible para evitar overflow)
                                        Flexible(
                                          child: Text(
                                            loc.infoFinca,
                                            style: TextStyle(
                                              color: colors.tertiary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 1,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 15),
                                    Text(
                                      loc.labelNombreFinca,
                                      style: TextStyle(
                                        color: colors.tertiary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      finca.nombre,
                                      style: TextStyle(
                                        color: colors.onPrimary,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      loc.labelDireccionFinca,
                                      style: TextStyle(
                                        color: colors.tertiary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      finca.direccion,
                                      style: TextStyle(
                                        color: colors.onPrimary,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      loc.labelPresentacionFinca,
                                      style: TextStyle(
                                        color: colors.tertiary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      finca.presentacion,
                                      style: TextStyle(
                                        color: colors.onPrimary,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Sección de mapa (imagen estática) - TU CÓDIGO ORIGINAL
                          Expanded(
                            flex: 1,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black,
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loc.labelUbicacionFinca,
                                      style: TextStyle(
                                        color: colors.tertiary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    Center(
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: colors.surface,
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                          child: Image.asset(
                                            'assets/icon/finca.png',
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                            height: 220,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 60),

                    // Columna lateral derecha con datos dinámicos del usuario - TU CÓDIGO ORIGINAL
                    Center(
                      child: Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(70),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black,
                                blurRadius: 10,
                                spreadRadius: 2,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: ScrollConfiguration(
                            behavior: ScrollConfiguration.of(context).copyWith(
                              scrollbars: false, // Oculta la barra de scroll
                            ),
                            child: SingleChildScrollView(
                              child: userInfoSection,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 20),
                  ],
                ),
              );
            }
          },
        );
      },
    );
  }
}
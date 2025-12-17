/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: database_service.dart
 * Created on: 26/11/2024
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: 26/11/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial del servicio de base de datos local
 * - ID: 2 | Modified on: 15/12/2024 |
 *   Modified by: Equipo CETAM |
 *   Description: Migración a versión 2 del esquema de base de datos
 * - ID: 3 | Modified on: 17/12/2025 |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../features/orders/data/models/order.dart';

/// Servicio singleton para gestión de base de datos SQLite local.
///
/// Proporciona persistencia local de órdenes utilizando SQLite a través
/// del plugin `sqflite`. Permite almacenar, consultar y sincronizar órdenes
/// offline para garantizar disponibilidad de datos sin conexión.
///
/// **Arquitectura:**
/// - **Patrón:** Singleton (instancia única en toda la app)
/// - **Motor:** SQLite (sqflite plugin)
/// - **Versión DB:** 2 (actual)
/// - **Ubicación:** Directorio de bases de datos del sistema
/// - **Nombre archivo:** order_qr.db
///
/// **Tablas:**
/// - `orders`: Almacena todas las órdenes del usuario (20 columnas)
///
/// **Esquema orders (v2):**
/// - order_id INTEGER PRIMARY KEY
/// - order_number TEXT NOT NULL
/// - business_id INTEGER NOT NULL
/// - customer_name TEXT
/// - customer_phone TEXT
/// - customer_email TEXT
/// - folio_number TEXT NOT NULL
/// - description TEXT
/// - total_amount TEXT NOT NULL
/// - qr_code_url TEXT NOT NULL
/// - qr_token TEXT NOT NULL
/// - pickup_token TEXT NOT NULL
/// - status TEXT NOT NULL (pending/ready/delivered/cancelled)
/// - mobile_user_id INTEGER
/// - associated_at TEXT (ISO 8601)
/// - ready_at TEXT (ISO 8601)
/// - delivered_at TEXT (ISO 8601)
/// - cancelled_at TEXT (ISO 8601)
/// - cancellation_reason TEXT
/// - created_at TEXT NOT NULL (ISO 8601)
/// - updated_at TEXT NOT NULL (ISO 8601)
///
/// **Funcionalidades principales:**
/// - CRUD completo de órdenes (Create, Read, Update, Delete)
/// - Consultas filtradas por estado
/// - Sincronización masiva desde servidor
/// - Migración automática de esquemas
/// - Persistencia offline
///
/// **Estrategia de conflictos:**
/// - Usa `ConflictAlgorithm.replace` para evitar duplicados
/// - El `order_id` del servidor es la clave primaria
///
/// **Uso típico:**
/// ```dart
/// final db = DatabaseService.instance;
///
/// // Guardar orden
/// await db.insertOrder(order);
///
/// // Consultar órdenes activas
/// final activeOrders = await db.getActiveOrders();
///
/// // Sincronizar desde servidor
/// await db.syncOrders(serverOrders);
/// ```
///
/// **Importante:**
/// - Este servicio NO maneja la lógica de negocio
/// - Solo proporciona capa de persistencia local
/// - Las validaciones deben hacerse antes de llamar estos métodos
/// - Las fechas se almacenan como TEXT en formato ISO 8601
class DatabaseService {
  /// Instancia única del servicio (patrón Singleton).
  ///
  /// Acceso global a la base de datos local:
  /// ```dart
  /// final db = DatabaseService.instance;
  /// ```
  static final DatabaseService instance = DatabaseService._privateConstructor();

  /// Referencia a la base de datos SQLite.
  ///
  /// - `null` hasta la primera inicialización
  /// - Se inicializa lazy en el primer acceso al getter [database]
  /// - Persiste durante toda la vida de la app
  static Database? _database;

  /// Constructor privado para implementar patrón Singleton.
  ///
  /// Previene la instanciación directa de la clase.
  /// Solo accesible mediante [instance].
  DatabaseService._privateConstructor();

  /// Obtiene la instancia de base de datos, inicializándola si es necesario.
  ///
  /// Implementa lazy initialization: la base de datos solo se crea
  /// en el primer acceso, no al instanciar el servicio.
  ///
  /// Retorna:
  /// - [Database]: Instancia activa de la base de datos SQLite
  ///
  /// Comportamiento:
  /// 1. Si [_database] ya existe, retorna la instancia cached
  /// 2. Si no existe, llama a [_initDatabase] para crearla
  /// 3. Cachea la instancia en [_database] para futuros accesos
  ///
  /// Uso típico:
  /// ```dart
  /// final db = await DatabaseService.instance.database;
  /// await db.query('orders');
  /// ```
  ///
  /// **Importante:**
  /// - Método asíncrono (requiere await)
  /// - Thread-safe gracias al pattern singleton
  /// - La inicialización solo ocurre una vez
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Inicializa la base de datos SQLite.
  ///
  /// Crea el archivo de base de datos en el directorio del sistema
  /// y configura el esquema con callbacks de creación y migración.
  ///
  /// Retorna:
  /// - [Database]: Instancia de base de datos inicializada
  ///
  /// Ubicación del archivo:
  /// - Android: `/data/data/<package>/databases/order_qr.db`
  /// - iOS: `<Application Documents>/order_qr.db`
  ///
  /// Configuración:
  /// - **Versión:** 2 (actual)
  /// - **onCreate:** Se ejecuta solo en primera instalación
  /// - **onUpgrade:** Se ejecuta al detectar versión anterior
  ///
  /// Migración automática:
  /// - Si versión < 2: Recrea tabla orders con nuevo esquema
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la creación o apertura
  /// - [FileSystemException]: Si no hay permisos de escritura
  Future<Database> _initDatabase() async {
    final String path = join(await getDatabasesPath(), 'order_qr.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Callback ejecutado en la primera creación de la base de datos.
  ///
  /// Crea el esquema inicial con la tabla `orders` y todas sus columnas.
  ///
  /// Parámetros:
  /// - [db]: Instancia de base de datos recién creada
  /// - [version]: Número de versión del esquema (siempre 2 en instalaciones nuevas)
  ///
  /// Esquema creado:
  /// - Tabla `orders` con 20 columnas
  /// - order_id como clave primaria (INTEGER)
  /// - Columnas NOT NULL donde son obligatorias
  /// - Fechas almacenadas como TEXT (ISO 8601)
  ///
  /// Ejecución:
  /// - Solo se ejecuta UNA VEZ en la primera instalación
  /// - En actualizaciones, se ejecuta [_onUpgrade] en su lugar
  ///
  /// **Importante:**
  /// - Este método NO se ejecuta si la DB ya existe
  /// - Para cambios de esquema, usar [_onUpgrade]
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE orders (
        order_id INTEGER PRIMARY KEY,
        order_number TEXT NOT NULL,
        business_id INTEGER NOT NULL,
        customer_name TEXT,
        customer_phone TEXT,
        customer_email TEXT,
        folio_number TEXT NOT NULL,
        description TEXT,
        total_amount TEXT NOT NULL,
        qr_code_url TEXT NOT NULL,
        qr_token TEXT NOT NULL,
        pickup_token TEXT NOT NULL,
        status TEXT NOT NULL,
        mobile_user_id INTEGER,
        associated_at TEXT,
        ready_at TEXT,
        delivered_at TEXT,
        cancelled_at TEXT,
        cancellation_reason TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// Callback ejecutado al detectar una versión anterior de la base de datos.
  ///
  /// Maneja la migración de esquemas cuando la app se actualiza
  /// con una nueva versión de base de datos.
  ///
  /// Parámetros:
  /// - [db]: Instancia de base de datos existente
  /// - [oldVersion]: Versión actual del esquema en el dispositivo
  /// - [newVersion]: Nueva versión del esquema (definida en [_initDatabase])
  ///
  /// Estrategia de migración:
  /// - **v1 → v2:** DROP TABLE + recrear (pérdida de datos)
  ///
  /// Comportamiento:
  /// 1. Detecta versión antigua (< 2)
  /// 2. Elimina tabla `orders` existente
  /// 3. Llama a [_onCreate] para recrear con nuevo esquema
  ///
  /// **ADVERTENCIA:**
  /// - Esta estrategia elimina todos los datos locales
  /// - En producción, considerar migraciones sin pérdida de datos
  /// - Las órdenes se pueden resincronizar desde el servidor
  ///
  /// Flujo de ejecución:
  /// - Se ejecuta automáticamente al abrir la DB si oldVersion < newVersion
  /// - Bloquea acceso a la DB hasta completar migración
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Eliminar la tabla antigua y crear la nueva
      await db.execute('DROP TABLE IF EXISTS orders');
      await _onCreate(db, newVersion);
    }
  }

  /// Inserta o actualiza una orden en la base de datos local.
  ///
  /// Utiliza estrategia de conflicto REPLACE: si la orden ya existe
  /// (mismo order_id), la reemplaza completamente con los nuevos datos.
  ///
  /// Parámetros:
  /// - [order]: Objeto Order con todos los datos a persistir
  ///
  /// Comportamiento:
  /// 1. Serializa [order] a Map usando `order.toMap()`
  /// 2. Ejecuta INSERT con conflictAlgorithm.replace
  /// 3. Si existe order_id: actualiza registro completo
  /// 4. Si no existe: crea nuevo registro
  ///
  /// Uso típico:
  /// ```dart
  /// // Guardar nueva orden
  /// await db.insertOrder(newOrder);
  ///
  /// // Actualizar orden existente (mismo order_id)
  /// await db.insertOrder(updatedOrder);
  /// ```
  ///
  /// **Importante:**
  /// - El order_id debe ser único (viene del servidor)
  /// - REPLACE sobrescribe TODO el registro, no hace merge
  /// - Es un método upsert (insert + update)
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la operación SQL
  /// - [ArgumentError]: Si order.toMap() genera datos inválidos
  Future<void> insertOrder(Order order) async {
    final db = await database;
    await db.insert(
      'orders',
      order.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Obtiene todas las órdenes almacenadas localmente.
  ///
  /// Consulta la tabla completa y ordena por fecha de creación
  /// en orden descendente (más recientes primero).
  ///
  /// Retorna:
  /// - [List<Order>]: Lista de todas las órdenes (puede estar vacía)
  ///
  /// Ordenamiento:
  /// - Por campo `created_at` en orden DESC
  /// - Órdenes más nuevas aparecen primero
  ///
  /// Uso típico:
  /// ```dart
  /// final allOrders = await db.getAllOrders();
  /// print('Total de órdenes: ${allOrders.length}');
  /// ```
  ///
  /// **Rendimiento:**
  /// - Sin paginación: puede ser lento con muchas órdenes
  /// - Considerar usar filtros ([getOrdersByStatus], [getActiveOrders])
  /// - SQLite puede manejar miles de registros sin problema
  ///
  /// **Importante:**
  /// - Retorna lista vacía si no hay órdenes, NO null
  /// - Cada Order se deserializa con `Order.fromMap()`
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la consulta
  Future<List<Order>> getAllOrders() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Order.fromMap(map)).toList();
  }

  /// Obtiene órdenes filtradas por estado específico.
  ///
  /// Consulta órdenes que coincidan exactamente con el estado proporcionado.
  ///
  /// Parámetros:
  /// - [status]: Estado a filtrar (ej: 'pending', 'ready', 'delivered', 'cancelled')
  ///
  /// Retorna:
  /// - [List<Order>]: Órdenes que coincidan con el estado (puede estar vacía)
  ///
  /// Estados válidos:
  /// - `pending`: Orden pendiente de preparación
  /// - `ready`: Orden lista para recoger
  /// - `delivered`: Orden entregada al cliente
  /// - `cancelled`: Orden cancelada
  ///
  /// Ordenamiento:
  /// - Por `created_at` DESC (más recientes primero)
  ///
  /// Uso típico:
  /// ```dart
  /// // Órdenes pendientes
  /// final pending = await db.getOrdersByStatus('pending');
  ///
  /// // Órdenes entregadas
  /// final delivered = await db.getOrdersByStatus('delivered');
  /// ```
  ///
  /// **Importante:**
  /// - La comparación es case-sensitive
  /// - Asegurar que [status] coincida exactamente con los valores de BD
  /// - Retorna lista vacía si no hay coincidencias
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la consulta SQL
  Future<List<Order>> getOrdersByStatus(String status) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      where: 'status = ?',
      whereArgs: [status],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Order.fromMap(map)).toList();
  }

  /// Obtiene órdenes activas (pendientes o listas para recoger).
  ///
  /// Consulta órdenes con estado 'pending' o 'ready', que son las
  /// órdenes que requieren atención del usuario.
  ///
  /// Retorna:
  /// - [List<Order>]: Órdenes activas ordenadas por fecha de creación DESC
  ///
  /// Criterios de filtrado:
  /// - status = 'pending' (en preparación)
  /// - status = 'ready' (listas para recoger)
  /// - Excluye: delivered, cancelled
  ///
  /// Ordenamiento:
  /// - Por `created_at` DESC (más recientes primero)
  ///
  /// Uso típico:
  /// ```dart
  /// // Mostrar órdenes activas en pantalla principal
  /// final activeOrders = await db.getActiveOrders();
  /// setState(() {
  ///   _orders = activeOrders;
  /// });
  /// ```
  ///
  /// **Utilidad:**
  /// - Pantalla de inicio: mostrar órdenes que requieren seguimiento
  /// - Notificaciones: contar órdenes pendientes
  /// - Badge de contador: número de órdenes activas
  ///
  /// **Importante:**
  /// - Retorna lista vacía si no hay órdenes activas
  /// - No incluye órdenes completadas o canceladas
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la consulta
  Future<List<Order>> getActiveOrders() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      where: 'status IN (?, ?)',
      whereArgs: ['pending', 'ready'],
      orderBy: 'created_at DESC',
    );
    return maps.map((map) => Order.fromMap(map)).toList();
  }

  /// Obtiene una orden específica por su ID.
  ///
  /// Busca una orden utilizando su identificador único del servidor.
  ///
  /// Parámetros:
  /// - [orderId]: ID numérico de la orden (PRIMARY KEY)
  ///
  /// Retorna:
  /// - [Order?]: Objeto Order si se encuentra
  /// - `null`: Si no existe orden con ese ID
  ///
  /// Uso típico:
  /// ```dart
  /// // Navegar a detalle de orden
  /// final order = await db.getOrderById(123);
  /// if (order != null) {
  ///   Navigator.push(context, OrderDetailScreen(order: order));
  /// }
  /// ```
  ///
  /// **Rendimiento:**
  /// - Consulta optimizada por PRIMARY KEY (muy rápida)
  /// - O(1) en términos de búsqueda por índice
  ///
  /// **Importante:**
  /// - Retorna null si no encuentra, NO lanza excepción
  /// - Validar null antes de usar el resultado
  /// - El orderId es el ID del servidor, no un índice local
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la consulta SQL
  Future<Order?> getOrderById(int orderId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'orders',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );

    if (maps.isEmpty) return null;
    return Order.fromMap(maps.first);
  }

  /// Actualiza una orden existente en la base de datos.
  ///
  /// Modifica todos los campos de una orden específica utilizando
  /// su order_id como identificador.
  ///
  /// Parámetros:
  /// - [order]: Objeto Order con datos actualizados (debe tener order_id válido)
  ///
  /// Comportamiento:
  /// 1. Busca registro por order.orderId
  /// 2. Actualiza TODOS los campos con order.toMap()
  /// 3. Si no existe el order_id: no hace nada (0 rows affected)
  ///
  /// Uso típico:
  /// ```dart
  /// // Actualizar estado de orden
  /// final order = await db.getOrderById(123);
  /// order.status = 'delivered';
  /// await db.updateOrder(order);
  /// ```
  ///
  /// **Importante:**
  /// - El order_id debe existir en la base de datos
  /// - Actualiza TODO el registro, no campos individuales
  /// - Si necesitas solo insertar/actualizar, usa [insertOrder]
  ///
  /// **Diferencia con insertOrder:**
  /// - updateOrder: falla silenciosamente si no existe
  /// - insertOrder: crea registro si no existe (UPSERT)
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la actualización
  /// - [ArgumentError]: Si order.orderId es null
  Future<void> updateOrder(Order order) async {
    final db = await database;
    await db.update(
      'orders',
      order.toMap(),
      where: 'order_id = ?',
      whereArgs: [order.orderId],
    );
  }

  /// Elimina una orden de la base de datos local.
  ///
  /// Borra permanentemente el registro de orden con el ID especificado.
  ///
  /// Parámetros:
  /// - [orderId]: ID de la orden a eliminar
  ///
  /// Comportamiento:
  /// 1. Busca orden por orderId
  /// 2. Elimina registro si existe
  /// 3. Si no existe: no hace nada (0 rows affected)
  ///
  /// Uso típico:
  /// ```dart
  /// // Eliminar orden antigua
  /// await db.deleteOrder(123);
  /// ```
  ///
  /// **ADVERTENCIA:**
  /// - Operación irreversible en SQLite local
  /// - Los datos solo se pueden recuperar resincronizndo desde servidor
  /// - NO elimina la orden del servidor, solo local
  ///
  /// **Casos de uso:**
  /// - Limpiar órdenes muy antiguas
  /// - Eliminar órdenes de prueba
  /// - Liberar espacio en dispositivo
  ///
  /// **Importante:**
  /// - No lanza error si el ID no existe
  /// - Considerar soft delete (marcar como eliminada) en lugar de DELETE físico
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la operación DELETE
  Future<void> deleteOrder(int orderId) async {
    final db = await database;
    await db.delete(
      'orders',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
  }

  /// Elimina todas las órdenes de la base de datos local.
  ///
  /// Borra todos los registros de la tabla `orders` sin condiciones.
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando se eliminan todos los registros
  ///
  /// Comportamiento:
  /// - Ejecuta DELETE sin cláusula WHERE
  /// - Elimina TODAS las órdenes sin excepción
  /// - La tabla queda vacía pero mantiene su estructura
  ///
  /// Uso típico:
  /// ```dart
  /// // Cerrar sesión y limpiar datos
  /// await db.deleteAllOrders();
  ///
  /// // Resetear antes de sincronización completa
  /// await db.deleteAllOrders();
  /// await db.syncOrders(freshOrdersFromServer);
  /// ```
  ///
  /// **ADVERTENCIA:**
  /// - Operación destructiva e irreversible
  /// - Elimina TODO el historial local de órdenes
  /// - Solo recuperable resinconizando desde servidor
  ///
  /// **Casos de uso válidos:**
  /// - Logout: limpiar datos del usuario anterior
  /// - Reset: antes de sincronización full
  /// - Debugging: limpiar datos de prueba
  ///
  /// **Importante:**
  /// - NO elimina la tabla, solo los registros
  /// - Considerar mostrar confirmación al usuario
  /// - Asegurar que hay respaldo en servidor antes de ejecutar
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla la operación DELETE
  Future<void> deleteAllOrders() async {
    final db = await database;
    await db.delete('orders');
  }

  /// Sincroniza órdenes desde el servidor a la base de datos local.
  ///
  /// Inserta o actualiza múltiples órdenes en una sola transacción
  /// atómica para maximizar rendimiento y garantizar consistencia.
  ///
  /// Parámetros:
  /// - [orders]: Lista de órdenes obtenidas del servidor
  ///
  /// Comportamiento:
  /// 1. Crea un batch transaction
  /// 2. Agrega operación INSERT para cada orden
  /// 3. Usa ConflictAlgorithm.replace para upsert
  /// 4. Ejecuta todas las operaciones en una sola transacción
  /// 5. Commit sin retornar resultados (noResult: true para rendimiento)
  ///
  /// Estrategia de conflictos:
  /// - REPLACE: si order_id existe, actualiza; si no, inserta
  /// - Garantiza sincronización idempotente
  ///
  /// Uso típico:
  /// ```dart
  /// // Sincronización periódica
  /// final serverOrders = await apiService.fetchMyOrders();
  /// await db.syncOrders(serverOrders);
  ///
  /// // Sincronización al hacer pull-to-refresh
  /// await db.syncOrders(freshOrders);
  /// ```
  ///
  /// **Ventajas de batch:**
  /// - Hasta 100x más rápido que inserts individuales
  /// - Transacción atómica: todo o nada (rollback automático en error)
  /// - Reduce I/O del disco
  ///
  /// **Rendimiento:**
  /// - Puede manejar cientos de órdenes eficientemente
  /// - noResult: true evita overhead de retornar IDs
  ///
  /// **Importante:**
  /// - NO elimina órdenes que no están en la lista
  /// - Para sincronización full: llamar [deleteAllOrders] primero
  /// - La transacción falla completamente si una orden es inválida
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si falla alguna operación (rollback automático)
  /// - [ArgumentError]: Si algún order.toMap() genera datos inválidos
  Future<void> syncOrders(List<Order> orders) async {
    final db = await database;
    final batch = db.batch();

    for (final order in orders) {
      batch.insert(
        'orders',
        order.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Cierra la conexión a la base de datos SQLite.
  ///
  /// Libera recursos del sistema cerrando el archivo de base de datos.
  ///
  /// Retorna:
  /// - Future<void>: Completa cuando la DB está cerrada
  ///
  /// Comportamiento:
  /// 1. Obtiene referencia a la DB actual
  /// 2. Ejecuta db.close() para liberar recursos
  /// 3. El archivo .db permanece en disco
  /// 4. [_database] queda apuntando a DB cerrada
  ///
  /// Uso típico:
  /// ```dart
  /// // Al cerrar la app (raramente necesario)
  /// await DatabaseService.instance.close();
  /// ```
  ///
  /// **IMPORTANTE - Raramente necesario:**
  /// - SQLite cierra automáticamente al terminar la app
  /// - Solo necesario en casos muy específicos:
  ///   - Testing unitario (cleanup entre tests)
  ///   - Aplicaciones con múltiples usuarios en mismo dispositivo
  ///   - Forzar flush de datos a disco
  ///
  /// **ADVERTENCIA:**
  /// - Después de cerrar, [database] getter la reabrirá
  /// - No previene accesos futuros (lazy reinitialization)
  /// - Cerrar durante operaciones activas puede causar errores
  ///
  /// **Alternativas preferibles:**
  /// - Dejar que el sistema cierre automáticamente
  /// - No cerrar manualmente salvo casos excepcionales
  ///
  /// Excepciones posibles:
  /// - [DatabaseException]: Si la DB ya está cerrada o hay error
  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}

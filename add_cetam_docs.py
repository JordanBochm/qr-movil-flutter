#!/usr/bin/env python3
"""
Script para agregar documentación CETAM a archivos Dart automáticamente.

Genera:
- Cabeceras de prólogo CETAM
- Comentarios de clase con ///
- Comentarios de métodos con parámetros y retorno

Uso:
    python add_cetam_docs.py
"""

import os
import re
from datetime import datetime
from pathlib import Path
from typing import List, Tuple, Optional


class DartDocGenerator:
    """Generador de documentación CETAM para archivos Dart."""

    def __init__(self, project_root: str):
        self.project_root = Path(project_root)
        self.creation_date = "26/11/2024"
        self.modification_date = datetime.now().strftime("%d/%m/%Y")

    def generate_header(self, file_path: str) -> str:
        """Genera la cabecera de prólogo CETAM."""
        filename = Path(file_path).name

        return f"""/**
 * Company: CETAM
 * Project: Order QR Mobile - QRMFN
 * File: {filename}
 * Created on: {self.creation_date}
 * Created by: Equipo CETAM
 * Approved by: QA CETAM
 *
 * Changelog:
 * - ID: 1 | Modified on: {self.creation_date} |
 *   Modified by: Equipo CETAM |
 *   Description: Implementación inicial
 * - ID: 2 | Modified on: {self.modification_date} |
 *   Modified by: Equipo CETAM |
 *   Description: Documentación completa según estándares CETAM
 */

"""

    def extract_class_info(self, content: str) -> Optional[dict]:
        """Extrae información de la clase principal del archivo."""
        # Buscar declaración de clase
        class_match = re.search(
            r'class\s+(\w+)(?:\s+extends\s+\w+)?(?:\s+implements\s+[\w,\s]+)?(?:\s+with\s+[\w,\s]+)?\s*{',
            content
        )

        if not class_match:
            return None

        class_name = class_match.group(1)

        # Inferir tipo de clase
        class_type = self._infer_class_type(class_name, content)

        return {
            'name': class_name,
            'type': class_type
        }

    def _infer_class_type(self, class_name: str, content: str) -> str:
        """Infiere el tipo de clase basado en nombre y contenido."""
        name_lower = class_name.lower()

        if 'service' in name_lower:
            return 'service'
        elif 'provider' in name_lower or 'ChangeNotifier' in content:
            return 'provider'
        elif 'screen' in name_lower or 'Page' in name_lower or 'StatefulWidget' in content or 'StatelessWidget' in content:
            return 'screen'
        elif 'widget' in name_lower or 'Widget' in content:
            return 'widget'
        elif 'model' in name_lower or re.search(r'fromJson|toJson', content):
            return 'model'
        elif 'repository' in name_lower:
            return 'repository'
        else:
            return 'class'

    def generate_class_doc(self, class_info: dict, content: str) -> str:
        """Genera documentación para la clase."""
        class_type = class_info['type']
        class_name = class_info['name']

        # Plantillas según tipo
        templates = {
            'service': f"""/// Servicio para {self._humanize_name(class_name)}.
///
/// Proporciona funcionalidades para gestionar operaciones relacionadas
/// con {self._extract_domain(class_name)}.
///
/// **Responsabilidades:**
/// - Comunicación con APIs externas
/// - Procesamiento de datos
/// - Manejo de errores y excepciones""",

            'provider': f"""/// Provider para gestión de estado de {self._humanize_name(class_name)}.
///
/// Administra el estado y lógica de negocio utilizando el patrón Provider.
/// Notifica a los widgets suscritos cuando el estado cambia.
///
/// **Estado gestionado:**
/// - Datos de {self._extract_domain(class_name)}
/// - Estados de carga y error
/// - Interacciones del usuario""",

            'model': f"""/// Modelo de datos para {self._humanize_name(class_name)}.
///
/// Representa la estructura de datos de {self._extract_domain(class_name)}
/// con métodos de serialización/deserialización JSON.
///
/// **Propiedades:**
/// - Datos del dominio {self._extract_domain(class_name)}
/// - Métodos fromJson/toJson para API
/// - Validaciones de datos""",

            'screen': f"""/// Pantalla de {self._humanize_name(class_name)}.
///
/// Interfaz de usuario para {self._extract_domain(class_name)}.
/// Implementa la lógica de presentación y manejo de eventos.
///
/// **Funcionalidades:**
/// - Renderizado de UI
/// - Manejo de interacciones
/// - Navegación entre pantallas""",

            'widget': f"""/// Widget reutilizable {self._humanize_name(class_name)}.
///
/// Componente de UI personalizado para {self._extract_domain(class_name)}.
///
/// **Características:**
/// - Componente reutilizable
/// - Propiedades configurables
/// - Estilo institucional CETAM""",
        }

        return templates.get(class_type, f"/// {class_name}.\n///\n/// Clase para {self._extract_domain(class_name)}.")

    def _humanize_name(self, name: str) -> str:
        """Convierte nombre de clase a descripción humanizada."""
        # Remover sufijos comunes
        name = re.sub(r'(Service|Provider|Screen|Widget|Model|Repository)$', '', name)
        # Insertar espacios antes de mayúsculas
        name = re.sub(r'([A-Z])', r' \1', name).strip()
        return name.lower()

    def _extract_domain(self, name: str) -> str:
        """Extrae el dominio/contexto del nombre de clase."""
        name = re.sub(r'(Service|Provider|Screen|Widget|Model|Repository)$', '', name)
        name = re.sub(r'([A-Z])', r' \1', name).strip().lower()
        return name

    def extract_methods(self, content: str) -> List[dict]:
        """Extrae información de métodos públicos."""
        methods = []

        # Pattern para métodos
        method_pattern = r'(?:Future<(\w+(?:<[\w,\s]+>)?)>|(\w+(?:<[\w,\s]+>)?)|void)\s+(\w+)\s*\((.*?)\)\s*(?:async)?\s*{'

        for match in re.finditer(method_pattern, content, re.MULTILINE | re.DOTALL):
            return_type = match.group(1) or match.group(2) or 'void'
            method_name = match.group(3)
            params_str = match.group(4)

            # Ignorar métodos privados
            if method_name.startswith('_'):
                continue

            # Parsear parámetros
            params = self._parse_parameters(params_str)

            methods.append({
                'name': method_name,
                'return_type': return_type,
                'parameters': params,
                'is_async': 'Future' in return_type
            })

        return methods

    def _parse_parameters(self, params_str: str) -> List[dict]:
        """Parsea string de parámetros a lista de diccionarios."""
        if not params_str.strip():
            return []

        params = []
        # Simplificado: dividir por comas (no maneja casos complejos)
        parts = params_str.split(',')

        for part in parts:
            part = part.strip()
            if not part:
                continue

            # Detectar required, tipo, nombre
            is_required = 'required' in part
            part = part.replace('required', '').strip()

            # Extraer tipo y nombre
            tokens = part.split()
            if len(tokens) >= 2:
                param_type = tokens[0]
                param_name = tokens[1].rstrip(';')

                params.append({
                    'type': param_type,
                    'name': param_name,
                    'required': is_required
                })

        return params

    def generate_method_doc(self, method_info: dict) -> str:
        """Genera documentación para un método."""
        method_name = method_info['name']
        return_type = method_info['return_type']
        parameters = method_info['parameters']

        # Humanizar nombre del método
        description = self._humanize_method_name(method_name)

        doc = f"  /// {description}.\n  ///\n"

        # Agregar parámetros
        if parameters:
            doc += "  /// Parámetros:\n"
            for param in parameters:
                param_desc = self._generate_param_description(param)
                doc += f"  /// - [{param['name']}]: {param_desc}\n"
            doc += "  ///\n"

        # Agregar retorno
        if return_type != 'void':
            doc += f"  /// Retorna:\n  /// - [{return_type}]: Resultado de la operación\n"

        return doc

    def _humanize_method_name(self, name: str) -> str:
        """Convierte nombre de método a descripción."""
        # Patrones comunes
        if name.startswith('get'):
            return f"Obtiene {name[3:].lower()}"
        elif name.startswith('fetch'):
            return f"Consulta {name[5:].lower()}"
        elif name.startswith('load'):
            return f"Carga {name[4:].lower()}"
        elif name.startswith('save'):
            return f"Guarda {name[4:].lower()}"
        elif name.startswith('delete'):
            return f"Elimina {name[6:].lower()}"
        elif name.startswith('update'):
            return f"Actualiza {name[6:].lower()}"
        elif name.startswith('create'):
            return f"Crea {name[6:].lower()}"
        elif name.startswith('is'):
            return f"Verifica si {name[2:].lower()}"
        elif name.startswith('has'):
            return f"Verifica si tiene {name[3:].lower()}"
        else:
            return name

    def _generate_param_description(self, param: dict) -> str:
        """Genera descripción de parámetro."""
        param_name = param['name']
        param_type = param['type']

        # Descripciones básicas según tipo común
        if 'String' in param_type:
            if 'email' in param_name.lower():
                return "Correo electrónico"
            elif 'password' in param_name.lower():
                return "Contraseña"
            elif 'name' in param_name.lower():
                return "Nombre"
            elif 'id' in param_name.lower():
                return "Identificador"
            else:
                return f"Cadena de texto para {param_name}"
        elif 'int' in param_type.lower():
            return f"Valor numérico para {param_name}"
        elif 'bool' in param_type.lower():
            return f"Indicador booleano"
        else:
            return f"Datos de tipo {param_type}"

    def process_file(self, file_path: str) -> bool:
        """Procesa un archivo Dart y agrega documentación."""
        try:
            with open(file_path, 'r', encoding='utf-8') as f:
                original_content = f.read()

            # Verificar si ya tiene documentación CETAM
            if '* Company: CETAM' in original_content:
                print(f"⏭️  Ya documentado: {file_path}")
                return False

            # Extraer imports
            imports_match = re.search(r'^((?:import\s+.*?;\s*)+)', original_content, re.MULTILINE)
            imports = imports_match.group(1) if imports_match else ''

            # Contenido después de imports
            content_after_imports = original_content[len(imports):] if imports else original_content

            # Generar cabecera
            header = self.generate_header(file_path)

            # Extraer info de clase
            class_info = self.extract_class_info(content_after_imports)

            if not class_info:
                print(f"⚠️  No se encontró clase en: {file_path}")
                return False

            # Generar doc de clase
            class_doc = self.generate_class_doc(class_info, content_after_imports)

            # Insertar documentación de clase antes de 'class'
            content_with_class_doc = re.sub(
                r'(class\s+\w+)',
                f'{class_doc}\n\\1',
                content_after_imports,
                count=1
            )

            # Extraer y documentar métodos
            methods = self.extract_methods(content_with_class_doc)

            # Insertar docs de métodos (simplificado)
            final_content = content_with_class_doc
            for method in methods[:10]:  # Limitar a primeros 10 métodos
                method_doc = self.generate_method_doc(method)
                # Buscar el método y agregar doc antes
                pattern = rf'(\s+)((?:Future<\w+(?:<[\w,\s]+>)?>|\w+(?:<[\w,\s]+>)?|void)\s+{method["name"]}\s*\()'
                replacement = rf'\1{method_doc}\1\2'
                final_content = re.sub(pattern, replacement, final_content, count=1)

            # Ensamblar archivo completo
            documented_content = header + imports + final_content

            # Escribir archivo
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(documented_content)

            print(f"✅ Documentado: {file_path}")
            return True

        except Exception as e:
            print(f"❌ Error en {file_path}: {str(e)}")
            return False

    def process_directory(self, directory: str, extensions: List[str] = ['.dart']):
        """Procesa todos los archivos Dart en un directorio recursivamente."""
        processed = 0
        skipped = 0
        errors = 0

        for root, dirs, files in os.walk(directory):
            # Ignorar directorios generados
            if 'flutter_gen' in root or '.dart_tool' in root:
                continue

            for file in files:
                if any(file.endswith(ext) for ext in extensions):
                    file_path = os.path.join(root, file)

                    # Ignorar archivos generados
                    if file.endswith('.g.dart') or file.endswith('.freezed.dart'):
                        continue

                    result = self.process_file(file_path)
                    if result:
                        processed += 1
                    elif result is False and '* Company: CETAM' in open(file_path, 'r', encoding='utf-8').read():
                        skipped += 1
                    else:
                        errors += 1

        return processed, skipped, errors


def main():
    """Función principal."""
    print("=" * 60)
    print("🚀 GENERADOR DE DOCUMENTACIÓN CETAM PARA DART")
    print("=" * 60)
    print()

    # Detectar raíz del proyecto
    project_root = os.getcwd()
    lib_path = os.path.join(project_root, 'lib')

    if not os.path.exists(lib_path):
        print("❌ No se encontró directorio 'lib'. Asegúrate de estar en la raíz del proyecto.")
        return

    generator = DartDocGenerator(project_root)

    # Procesar categorías
    categories = [
        ('Servicios de Auth', 'lib/features/auth/data/services'),
        ('Modelos de Auth', 'lib/features/auth/data/models'),
        ('Servicios Core', 'lib/core/connection'),
        ('Servicios Core', 'lib/core/usecases'),
        ('Servicios de Businesses', 'lib/features/businesses/data/services'),
        ('Modelos de Businesses', 'lib/features/businesses/data/models'),
        ('Servicios de Chat', 'lib/features/chat/data/services'),
        ('Modelos de Chat', 'lib/features/chat/data/models'),
        ('Servicios de Orders', 'lib/features/orders/data/services'),
        ('Modelos de Orders', 'lib/features/orders/data/models'),
        ('Providers', 'lib/features/*/presentation/providers'),
        ('Widgets Core', 'lib/core/widgets'),
        ('Pantallas', 'lib/features/*/presentation/screens'),
    ]

    total_processed = 0
    total_skipped = 0
    total_errors = 0

    for category_name, pattern in categories:
        if '*' in pattern:
            # Expandir patrón con glob
            import glob
            paths = glob.glob(os.path.join(project_root, pattern))
        else:
            paths = [os.path.join(project_root, pattern)]

        for path in paths:
            if os.path.exists(path):
                print(f"\n📁 Procesando: {category_name} ({path})")
                print("-" * 60)
                processed, skipped, errors = generator.process_directory(path)
                total_processed += processed
                total_skipped += skipped
                total_errors += errors

    print()
    print("=" * 60)
    print("📊 RESUMEN")
    print("=" * 60)
    print(f"✅ Archivos documentados: {total_processed}")
    print(f"⏭️  Archivos omitidos (ya documentados): {total_skipped}")
    print(f"❌ Errores: {total_errors}")
    print()
    print("🎉 ¡Proceso completado!")
    print("=" * 60)


if __name__ == '__main__':
    main()

# Crudzaso Delivery Ops (CDO) - Modelo Relacional

¡Hola! Este repositorio contiene el diseño, scripts y consultas para el módulo de operaciones "Crudzaso Delivery Ops", creado para administrar los pedidos de un marketplace de productos digitales.

El trabajo fue diseñado para correr sobre PostgreSQL y cubre todo desde la estructura de tablas, hasta el llenado de datos y consultas de reporte.

## 1. Diseño y Normalización (DER)

Armé el modelo pensando en reducir la redundancia y asegurar que la base no se llene de datos duplicados y termine siendo inmanejable. 

* **Normalización (3FN)**:
  - Básicamente, separé a los clientes (`customers`) y vendedores (`sellers`) en vez de meterlos a todos en una sola tabla de "usuarios". Operativamente sus datos de negocio y reportes son distintos, no valía la pena forzarlos juntos.
  - Los productos están en su propia tabla con llaves foráneas a la tabla de vendedores y a `categories`. Así no escribimos a cada rato qué vendedor vende qué cosa... solo referenciamos su ID.
  - Hay una tabla intermedia clásica que es `order_items` para romper la cardinalidad de muchos a muchos entre las órdenes y los productos. Ojo aquí: copié el precio (`unit_price`) al ítem de la orden para tener el histórico. Si mañana el vendedor sube el precio de la mentoría, mi orden pasada no va a cambiar de total de la nada.

* **¿Por qué separé los pagos y el historial de estados de la orden?**
  - En la vida real la gente falla pagos (sin saldo, bloqueo del banco), así que no basta con un campo "estado_pago" en la orden. La tabla `payments` permite registrar todos los reintentos hasta que pasa el de 'APPROVED'.
  - La tabla `order_status_history` es mi tabla de auditoría. Si no hiciera esta, nunca sabría qué operador pasó una orden de "PENDIENTE" a "PAGADO", ni a qué hora.

## 2. Decisiones sobre Índices (Plus!)

Añadí un par de índices que van a servir muchísimo cuando la tabla crezca:

1. `CREATE INDEX idx_orders_customer_status ON orders(customer_id, status);`
   - **Qué optimiza:** La búsqueda rápida cuando el cliente entra a su perfil y quiere ver "Mis pedidos activos" o "Mis compras entregadas".
   - **Por qué esos campos:** Son los dos parámetros exactos que se van a cruzar el 90% del tiempo en el lado del cliente (frontend).

2. `CREATE INDEX idx_payments_order_status ON payments(order_id, status);`
   - **Qué optimiza:** La validación rapidísima de saber si una orden ya fue pagada. 
   - **Por qué esos campos:** Como tenemos la regla de que solo puede haber 1 pago aprobado por pedido, necesitamos consultar que no se duplique esto.

## 3. Investigación 

### ¿Qué es una migración?
Básicamente, una migración es un script de modificaciones a la estructura de tu base de datos (crear tablas, agregar columnas), escrito de tal forma que se ejecuta automáticamente de forma secuencial.

- **Para qué se usa:** En los trabajos reales no puedes andar dándole clic derecho -> "Crear Tabla" a la base de datos de producción. Las migraciones versionan tu esquema de datos, lo mismo que Git hace de tu código. 
- **Ventajas frente a lo manual:** Nos quita de encima el doloroso "corrá este script y crucemos los dedos". Si mi colega hace un cambio en su compu, hace su commit de la migración y cuando yo la bajo del repo, mi base local se actualiza solita a como debe estar. Todos los devs trabajan en la misma estructura.

### ¿Qué es un seed (seeding)?
Es la fase de inyección o "sembrado" de datos iniciales en la base de datos.
- **Para qué se usa:** Para no abrir tu sistema con las tablas vacías. Prepara catálogos y data base que necesita la app (e.g. roles y estatus).
- **Datos de prueba vs Datos iniciales vs Datos de negocio:** 
  - *Datos de prueba:* Data falsa creada para llenar volumen y ver que la tabla aguante (ej. clientes Random123).
  - *Datos iniciales o de negocio:* Lo que la aplicación necesita para funcionar de verdad, como categorías predefinidas o el super admin por defecto.
- **Evitar datos rotos:** Si vamos a mandar un seed, tiene que estar codeado de tal forma que no pise a usuarios reales en producción de equivocación (haciendo updates raros). Siempre se recomienda insertar con el principio del ON CONFLICT o revisando que esté vacío antes de hacerlo.

## 4. ¿Cómo echar a andar esto?

El proyecto está estructurado para correrse de un tirón sin pelear con IDs:

1. Levanta tu motor PostgreSQL e ingresa (usando DBeaver, pgAdmin, DataGrip o `psql`).
2. Entra a la carpeta `/sql` del repo.
3. Tienes que crear el namespace con `CREATE DATABASE delivery_ops;` y ponerte a usarlo.
4. Corre los archivos en este orden estricto:
   - `01_ddl.sql` (Crea la estructura firme, constraints y llaves)
   - `02_dml.sql` (Mete la data realista y sus cálculos asociados)
   - `03_dql.sql` (Las consultas de los reportes operativos y analíticos avanzados)
   - `04_plus.sql` (Genera la poderosa vista y nuestro Stored Procedure).

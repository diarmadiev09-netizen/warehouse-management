# Қоймадағы тауар қозғалысын есепке алу жүйесі

Бір жоба екі пәнге арналған:

- **«Java-дағы клиент-серверлік қосымшалар»**: TCP клиент-сервер және Spring Boot REST API (JPA, DTO, Validation, Security).
- **«Мәліметтер базасын басқару жүйесін жасау»**: PostgreSQL дерекқоры (триггерлер, функциялар, процедуралар, рөлдер), SQL-сұраныстар және EXPLAIN ANALYZE эксперименті.

**Мақсаты.** Жүйе бірнеше қоймадағы тауарлардың қозғалысын тіркейді: кіріс, шығыс, қоймалар арасындағы ауыстыру және есептен шығару. Ағымдағы қалдық автоматты есептеледі, минимумнан төмен түскен тауарлар анықталады, сатылым мен айналым бойынша есептер беріледі.

## Технологиялар

| Деңгей | Технология |
|---|---|
| Тіл | Java 21 (JDK 21+, тексерілген: Temurin 25) |
| Сервер | Spring Boot 4.1.2: Spring Web MVC, Spring Data JPA (Hibernate 7), Bean Validation, Spring Security |
| Деректер қоры | PostgreSQL 17 (Docker), JDBC драйвері, HikariCP |
| Клиент | HTML + CSS + JavaScript (бір беттік қосымша, `app/src/main/resources/static`) |
| Құрастыру | Maven (Maven Wrapper `mvnw.cmd`) |
| Тестілеу | PowerShell + curl (`tests/api-tests.ps1`), IntelliJ HTTP Client (`tests/requests.http`) |
| TCP демо | `java.net.Socket`, `ServerSocket`, `ExecutorService` |

## Іске қосу

Алдымен Docker Desktop пен JDK 21+ орнатылуы керек. IntelliJ IDEA ішіндегі JDK да жеткілікті.

**Ең оңай жолы — бір команда.** Docker Desktop ашық тұрғанда `warehouse` папкасында мына команданы орындаңыз:

```powershell
powershell -ExecutionPolicy Bypass -File start.ps1
```

Скрипт дерекқорды көтереді, жұмыс істейтін JDK-ны өзі табады (`JAVA_HOME` → `%USERPROFILE%\.jdks` → `Program Files`) және қосымшаны іске қосады. Төменде дәл осы қадамдар қолмен жазылған.

> Егер `.\mvnw.cmd` ешнәрсе шығармай тоқтап қалса, жүйелік `java.exe` бұзық болуы мүмкін. Онда алдымен `JAVA_HOME`-ды дұрыс JDK-ға бағыттаңыз, мысалы: `$env:JAVA_HOME="$env:USERPROFILE\.jdks\temurin-25.0.4.1"`.

**1. Дерекқорды іске қосу.** Контейнер алғаш іске қосылғанда `db/01…05_*.sql` скрипттері автоматты орындалады: кестелер, триггерлер, функциялар, рөлдер және тест деректері құрылады. Дерекқор порты — `15432`.

```powershell
cd warehouse
docker compose up -d
```

**2. Spring Boot қосымшасын іске қосу.** Қосымша http://localhost:8080 мекенжайында ашылады. Оны IntelliJ IDEA-дан да іске қосуға болады: `WarehouseApplication` → Run.

```powershell
cd app
.\mvnw.cmd spring-boot:run
```

**3. HTTP тесттерін іске қосу.** Тесттерді басқа терминалда, қосымша жұмыс істеп тұрғанда іске қосыңыз.

```powershell
powershell -ExecutionPolicy Bypass -File tests\api-tests.ps1
```

**4. TCP демоны іске қосу.** Сервер мен клиент екі бөлек терминалда іске қосылады. Сервер:

```powershell
cd tcp-demo
java TcpServer.java 5050
```

Клиент интерактивті режимде:

```powershell
java TcpClient.java localhost 5050
```

**Демо-пайдаланушылар (веб-интерфейс және API):**

| Логин | Құпиясөз | Рөл |
|---|---|---|
| `admin` | `admin123` | ADMIN |
| `keeper` | `keeper123` | USER (қоймашы) |

**Орта айнымалылары.** Дерекқорға басқа мекенжаймен қосылу үшін `WAREHOUSE_DB_URL`, `WAREHOUSE_DB_USER` және `WAREHOUSE_DB_PASSWORD` айнымалыларын беруге болады. Әдепкі мәндер:

- `jdbc:postgresql://localhost:15432/warehouse_db`
- логин `wh_app`

Қосымша `postgres` суперпайдаланушысымен емес, ең аз құқығы бар `wh_app` логинімен қосылады.

> Барлық құпиясөздер тек оқу демонстрациясына арналған. Дерекқордағы адамдар, компаниялар, телефондар мен БСН ойдан алынған.

## Деректер қорының сипаттамасы

Дерекқорда 10 кесте бар (`db/01_schema.sql`). ER-диаграмма: `docs/img/er_diagram.png`.

| Кесте | Мазмұны | Байланыстар |
|---|---|---|
| `categories` | тауар санаттары | 1:N → products |
| `suppliers` | жеткізушілер (БСН, email CHECK) | M:N → products |
| `warehouses` | қоймалар | 1:N → employees, stock, movements |
| `employees` | қызметкерлер | N:1 → warehouses |
| `products` | тауарлар (артикул форматы CHECK, баға ≥ 0) | N:1 → categories |
| `product_suppliers` | тауар–жеткізуші байланыс кестесі | M:N |
| `stock` | ағымдағы қалдық, PK = (warehouse_id, product_id), `quantity ≥ 0` | тек триггер өзгертеді |
| `movements` | қозғалыс құжаты: IN / OUT / TRANSFER / WRITE_OFF | N:1 → warehouses, suppliers, employees |
| `movement_items` | құжат жолдары | N:1 → movements (CASCADE), products |
| `stock_audit` | қалдық өзгерістерінің журналы | триггермен толтырылады |

Тест деректері: 30 тауар, 591 құжат, 1377 жол.

**Дерекқордағы бизнес-логика** (`db/02_triggers.sql`, `db/03_server_objects.sql`):

- **Қалдықты жаңарту.** `movement_items` кестесіне жол қосылғанда `trg_movement_items_apply` триггері қалдықты өзгертеді. Ол жолды `SELECT … FOR UPDATE` арқылы бұғаттайды. Қалдық жеткіліксіз болса, триггер қате береді: `SQLSTATE 23514`.
- **Сторно.** Құжатты жойғанда (`trg_movements_reverse`) қалдық кері қайтарылады.
- **Аудит.** Қалдықтың әр өзгерісі `stock_audit` журналына жазылады.
- **Көріністер:** `v_stock_details`, `v_movement_journal`, `v_warehouse_summary`; материалданған көрініс `mv_product_turnover`.
- **Функциялар:** `fn_product_balance(тауар, күн, қойма)`, `fn_low_stock(қойма)`.
- **Процедуралар:** `sp_register_movement(…, JSONB жолдар)`, `sp_refresh_reports()`.
- **Рөлдер** (`db/04_security.sql`): `wh_admin_role`, `wh_keeper_role`, `wh_analyst_role`, сондай-ақ қосымшаның логині `wh_app`.

## Жоба құрылымы

```
warehouse/
├── docker-compose.yml            PostgreSQL 17 (порт 15432)
├── db/                           SQL-скрипттер (01–05 автоматты), demo/06–12, research/13, backup.ps1
├── app/                          Spring Boot жобасы
│   └── src/main/java/kz/university/warehouse
│       ├── controller/           REST контроллерлер (HTTP қабаты)
│       ├── service/              бизнес-логика, @Transactional, Entity ↔ DTO
│       ├── repository/           Spring Data JPA репозиторийлері, JdbcTemplate (есептер)
│       ├── entity/               JPA Entity кластары
│       ├── dto/                  кіріс/шығыс DTO (record) + валидация
│       ├── exception/            GlobalExceptionHandler (400/404/409)
│       ├── config/               SecurityConfig (USER, ADMIN)
│       └── WarehouseApplication.java
├── tcp-demo/                     TcpServer.java, TcpClient.java
├── tests/                        api-tests.ps1, latency.ps1, requests.http
├── backup/                       эксперимент нәтижелері (CSV); pg_dump көшірмелері осында жазылады
└── docs/                         суреттер, орындалу нәтижелері (results/)
```

### Controller → Service → Repository

| Қабат | Кластар | Міндеті |
|---|---|---|
| Controller | `ProductController`, `CategoryController`, `DirectoryController`, `MovementController`, `ReportController`, `AdminController`, `PublicController` | HTTP сұранысын қабылдау, `@Valid`, мәртебе коды |
| Service | `ProductService`, `CategoryService`, `DirectoryService`, `MovementService`, `ReportService`, `DtoMapper` | бизнес-ережелер, транзакциялар, DTO түрлендіру |
| Repository | `ProductRepository`, `CategoryRepository`, `SupplierRepository`, `WarehouseRepository`, `EmployeeRepository`, `MovementRepository` (`JpaRepository`), `ReportRepository` (`JdbcTemplate`) | дерекқормен жұмыс |

Тәуелділіктер конструктор арқылы енгізіледі (Dependency Injection).

**JPA байланыстары** (`docs/img/jpa_relations.png`):

- `Category` 1:N `Product` — `@OneToMany` / `@ManyToOne`;
- `Product` M:N `Supplier` — `@ManyToMany` + `@JoinTable`;
- `Movement` 1:N `MovementItem` — cascade;
- `Employee` N:1 `Warehouse`;
- `Stock` — `@EmbeddedId` + `@MapsId`.

## REST API endpoint тізімі

| Әдіс | Endpoint | Сипаттама | Рөл |
|---|---|---|---|
| GET | `/api/public/info` | жүйе туралы ақпарат | ашық |
| GET | `/api/auth/me` | ағымдағы пайдаланушы және рөлі | USER, ADMIN |
| GET | `/api/products?search=&categoryId=&active=` | тауарлар, іздеу, сүзгі | USER, ADMIN |
| GET | `/api/products/{id}` | бір тауар | USER, ADMIN |
| POST | `/api/products` | тауар қосу → 201 | ADMIN |
| PUT | `/api/products/{id}` | тауарды өзгерту | ADMIN |
| DELETE | `/api/products/{id}` | тауарды жою → 204 | ADMIN |
| GET / POST / PUT / DELETE | `/api/categories`, `/api/categories/{id}` | санаттар CRUD | GET: USER; өзгерту: ADMIN |
| GET / POST / PUT / DELETE | `/api/suppliers`, `/api/suppliers/{id}` | жеткізушілер CRUD | GET: USER; өзгерту: ADMIN |
| GET | `/api/warehouses`, `/api/warehouses/{id}`, `/api/warehouses/{id}/stock` | қоймалар, қойма қалдықтары | USER, ADMIN |
| GET | `/api/employees` | қызметкерлер | USER, ADMIN |
| GET | `/api/movements?type=&warehouseId=&from=&to=` | құжаттар | USER, ADMIN |
| GET | `/api/movements/{id}` | құжат жолдарымен | USER, ADMIN |
| POST | `/api/movements` | құжат тіркеу → 201 | USER, ADMIN |
| DELETE | `/api/movements/{id}` | құжатты жою (сторно) → 204 | ADMIN |
| GET | `/api/stock?warehouseId=&status=&search=` | қалдықтар | USER, ADMIN |
| GET | `/api/reports/warehouses` | қоймалар бойынша құн | USER, ADMIN |
| GET | `/api/reports/low-stock` | минимумнан төмен тауарлар | USER, ADMIN |
| GET | `/api/reports/turnover?limit=10` | ТОП тауар айналымы (MV) | USER, ADMIN |
| GET | `/api/reports/monthly-sales` | айлық сатылым (CTE + LAG) | USER, ADMIN |
| GET | `/api/reports/balance/{productId}?date=` | тауардың күндегі қалдығы | USER, ADMIN |
| GET | `/api/admin/audit?limit=50` | қалдық өзгерістерінің журналы | ADMIN |
| POST | `/api/admin/refresh-reports` | материалданған көріністі жаңарту | ADMIN |

Барлығы 33 endpoint.

## JSON сұраныс және жауап мысалдары

Төмендегі мысалдар іске қосылған қосымшадан алынған нақты жауаптар.

**Тауар қосу (`POST /api/products`, admin) → `201 Created`.** Сұраныс:

```json
{"sku":"KN-5099","name":"Степлер №24/6, 30 парақ","categoryId":5,"unit":"дана",
 "price":2490.00,"minStock":10,"supplierIds":[4]}
```

Жауап:

```json
{"id":41,"sku":"KN-5099","name":"Степлер №24/6, 30 парақ","categoryId":5,
 "categoryName":"Кеңсе тауарлары","unit":"дана","price":2490.00,"minStock":10,
 "active":true,"totalStock":0,"suppliers":[{"id":4,"name":"«КеңсеПро» ЖК"}],"updatedAt":null}
```

**Қате деректер → `400 Bad Request`.** Сұраныс:

```json
{"sku":"abc","name":"","categoryId":1,"unit":"шт","price":-5,"minStock":-1}
```

Жауап:

```json
{"status":400,"error":"Bad Request","message":"Деректер тексеруден өтпеді","path":"/api/products",
 "fieldErrors":{"minStock":"Минималды қалдық 0-ден кем болмауы тиіс",
                "name":"Атауы 2-150 таңба болуы тиіс",
                "price":"Баға теріс болмауы тиіс",
                "sku":"Артикул форматы: 2-4 бас әріп, сызықша, 3-6 цифр (мыс. EL-1001)",
                "unit":"Өлшем бірлігі: дана, кг, л, м, қорап"}}
```

**Қалдықтан көп шығыс (`POST /api/movements`, keeper) → `409 Conflict`.** Құжатты PostgreSQL триггері тоқтатады. Сұраныс:

```json
{"type":"OUT","warehouseId":1,"employeeId":2,"note":"Бөлшек сауда",
 "items":[{"productId":2,"quantity":99999}]}
```

Жауап:

```json
{"status":409,"error":"Conflict","message":"Қоймада тауар жеткіліксіз: қойма=1, тауар=2, қалдық=25, қажет=99999","path":"/api/movements"}
```

**Аутентификациясыз → `401`, USER рөлімен ADMIN әрекеті → `403`:**

```json
{"status":401,"error":"Unauthorized","message":"Аутентификация қажет: логин мен құпиясөзді көрсетіңіз","path":"/api/products"}
{"status":403,"error":"Forbidden","message":"Бұл әрекетке құқығыңыз жоқ (ADMIN рөлі қажет)","path":"/api/movements/1"}
```

## Валидация ережелері

| DTO.өріс | Ереже |
|---|---|
| `ProductRequest.sku` | `@NotBlank`, `@Pattern ^[A-Z]{2,4}-[0-9]{3,6}$` |
| `ProductRequest.name` | `@NotBlank`, `@Size(min=2, max=150)` |
| `ProductRequest.categoryId` | `@NotNull`, `@Positive` |
| `ProductRequest.unit` | `@Pattern` — дана, кг, л, м, қорап |
| `ProductRequest.price` | `@NotNull`, `@DecimalMin("0.00")`, `@Digits(integer=10, fraction=2)` |
| `ProductRequest.minStock` | `@NotNull`, `@Min(0)`, `@Max(100000)` |
| `CategoryDto.name` | `@NotBlank`, `@Size(min=2, max=100)` |
| `SupplierDto` | `bin` — `@Pattern` 12 цифр; `email` — `@Email`; `phone` — `@Pattern` |
| `MovementRequest` | `type`, `warehouseId`, `employeeId` — `@NotNull`; `items` — `@NotEmpty`, `@Size(max=100)`, `@Valid` |
| `MovementRequest.Item.quantity` | `@NotNull`, `@Min(1)`, `@Max(100000)` |

Bean Validation-нан кейін тағы екі деңгей тексереді:

- **Service** бизнес-ережелерді тексереді (`409`): артикул бірегей болуы керек, кіріс құжатында жеткізуші міндетті, қозғалысы бар тауарды жоюға болмайды.
- **PostgreSQL** өз шектеулерімен (CHECK, UNIQUE, FK) және триггерлерімен тексереді (`409`).

## Пайдаланушы рөлдері

Аутентификация — HTTP Basic, сессиясыз (stateless). Құпиясөздер BCrypt арқылы хэштеледі.

| Ресурс | Аутентификациясыз | USER (`keeper`) | ADMIN (`admin`) |
|---|---|---|---|
| Веб-интерфейс, `/api/public/**` | ✔ | ✔ | ✔ |
| `GET /api/**` | 401 | ✔ | ✔ |
| `POST /api/movements` | 401 | ✔ | ✔ |
| Анықтамалықтарды өзгерту (POST/PUT/DELETE) | 401 | 403 | ✔ |
| `DELETE /api/movements/{id}` | 401 | 403 | ✔ |
| `/api/admin/**` | 401 | 403 | ✔ |

## Тестілеу нәтижелері

`tests/api-tests.ps1`: **22 / 22 PASS**. Нәтижелер `docs/results/api_tests.csv` және `api_tests_console.txt` файлдарында.

| № | Сценарий | Күтілген | Нақты |
|---|---|---|---|
| 1 | GET ашық ресурс аутентификациясыз | 200 | 200 ✔ |
| 2 | Аутентификациясыз қорғалған ресурсқа кіру | 401 | 401 ✔ |
| 3 | Қате құпиясөзбен кіру | 401 | 401 ✔ |
| 4 | GET барлық тауарлар (USER) | 200 | 200 ✔ |
| 5 | GET бар тауар `/api/products/1` | 200 | 200 ✔ |
| 6 | GET жоқ тауар `/api/products/9999` | 404 | 404 ✔ |
| 7 | POST дұрыс тауар қосу (ADMIN) | 201 | 201 ✔ |
| 8 | POST қате деректер (валидация) | 400 | 400 ✔ |
| 9 | Қате дерек дерекқорға сақталмағанын тексеру | 0 жазба | 0 жазба ✔ |
| 10 | POST қайталанатын артикул | 409 | 409 ✔ |
| 11 | PUT тауарды өзгерту | 200 | 200 ✔ |
| 12 | USER арқылы ADMIN әрекеті | 403 | 403 ✔ |
| 13 | DELETE тауарды жою | 204 | 204 ✔ |
| 14 | DELETE қозғалысы бар тауар | 409 | 409 ✔ |
| 15 | POST шығыс құжаты (USER), триггер қалдықты азайтады | 201 | 201 ✔ |
| 16 | POST қалдықтан көп шығыс (триггер) | 409 | 409 ✔ |
| 17 | POST жеткізушісіз кіріс | 409 | 409 ✔ |
| 18 | POST жолсыз құжат (валидация) | 400 | 400 ✔ |
| 19 | USER құжатты жоя алмайды | 403 | 403 ✔ |
| 20 | DELETE құжат (ADMIN), сторно триггері | 204 | 204 ✔ |
| 21 | ADMIN арқылы рұқсат етілген ресурс (аудит) | 200 | 200 ✔ |
| 22 | GET айлық есеп (CTE + LAG) | 200 | 200 ✔ |

Скрипт өзі құрған деректерді соңында жояды, сондықтан оны қайта-қайта іске қосуға болады.

**Дерекқор тексерулері** (`db/demo/*.sql`, нәтижелері `docs/results/` ішінде):

- **Деректер сапасы:** 9 қате сценарийден бас тартылды, 5 сапа көрсеткіші 0-ге тең.
- **Транзакциялар:** ROLLBACK, SAVEPOINT, `FOR UPDATE`.
- **Қауіпсіздік:** рөлдер құқығы 8 тестпен тексерілді.
- **Резервтік көшіру:** `db/backup.ps1` іске қосылды; қалпына келтірілген дерекқор 14 көрсеткіш бойынша түпнұсқамен сәйкес келді.

**Индекс эксперименті** (`db/demo/12_experiment.sql`, 1 млн жол): индекс сұранысты 4,3–2561 есе жылдамдатты.

**Деректер көлемі мен индекс эксперименті** (`db/research/13_iros_experiment.sql`): үш сұраныс 1 000, 10 000, 100 000 және 1 000 000 жолда индекссіз және индекспен 5 реттен өлшенеді. Нәтижелер: `backup/iros_results.csv`. Қайта іске қосу:

```powershell
docker cp db/research/13_iros_experiment.sql warehouse-postgres:/tmp/iros.sql
docker exec warehouse-postgres psql -U postgres -d warehouse_db -f /tmp/iros.sql
```

**REST API кідірісі** (`tests/latency.ps1`, алдымен жоғарыдағы эксперимент орындалуы керек): толық HTTP уақыты мен SQL уақыты салыстырылады. Нәтижелер: `docs/results/latency_results.csv`.

## TCP клиент-сервер

`tcp-demo/TcpServer.java` — 5050 портындағы көпклиентті сервер. Әр клиент 10 ағынды пулдан бөлек ағында өңделеді. Командалар:

| Команда | Әрекет |
|---|---|
| `HELLO` | сәлемдесу |
| `STOCK <артикул>` | тауар қалдығы |
| `OUT <артикул> <саны>` | қалдықты атомарлы азайту |
| `LIST` | тауарлар тізімі |
| `TIME` | сервер уақыты |
| `BYE` | байланысты жабу |

Кез келген басқа мәтінге сервер «Хабарлама қабылданды: …» деп жауап береді.

```text
Client: Сәлем, сервер!
Server: Хабарлама қабылданды: Сәлем, сервер!
Client: STOCK EL-1001
Server: EL-1001 қалдығы: 98 дана
```

Клиент екі режимде жұмыс істейді:

- **интерактивті** (пернетақтадан): `java TcpClient.java`;
- **сценарий режимі:** `java TcpClient.java localhost 5050 "Сәлем, сервер!" HELLO BYE`.

Толық логтар: `docs/results/tcp_server.log`, `tcp_client.log`.

## Құжаттама

- `docs/img/` — диаграммалар мен скриншоттар.
- `docs/results/` — барлық скрипттердің нақты орындалу нәтижелері.

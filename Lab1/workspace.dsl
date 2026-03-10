workspace "Library Management System" "Lab 1 – Документирование архитектуры в Structurizr (Вариант 15)" {

    model {
        // Роли
        guest = person "Гость" "Незарегистрированный пользователь. Может искать книги, просматривать информацию о книгах, зарегистрироваться или авторизоваться в систему."
        reader = person "Читатель" "Зарегистрированный пользователь библиотеки. Может резервировать книги, управлять личным списком и оплачивать штрафы."
        librarian = person "Библиотекарь" "Сотрудник библиотеки. Управляет книгами, читателями, выдачами, возвратами, резервами и штрафами."

        // Внешние системы
        emailService = softwareSystem "Email Service" "Внешний сервис отправки email-уведомлений пользователям." "External"
        paymentSystem = softwareSystem "Payment System" "Внешняя платёжная система для оплаты штрафов." "External"

        // Основная система
        librarySystem = softwareSystem "Система управления библиотекой" "Веб-система библиотеки с публичным каталогом, личным кабинетом читателя и внутренним контуром библиотекаря." {

            // Клиент
            webApp = container "Web Application" "Браузерный интерфейс для гостей, читателей и библиотекарей." "Web UI"

            // Точка входа
            apiGateway = container "API Gateway" "Единая точка входа в backend API. Выполняет маршрутизацию запросов." "Nginx / Reverse Proxy"

            // Сервисы
            authService = container "Auth Service" "Регистрация, вход, управление ролями и сессиями пользователей." "FastAPI"
            catalogService = container "Catalog Service" "Управление каталогом книг, поиск по названию и автору, просмотр карточек книг." "FastAPI"
            readerService = container "Reader Service" "Управление профилями читателей, поиск пользователей, wishlist и список прочитанных книг." "FastAPI"
            circulationService = container "Circulation Service" "Выдача, возврат, резервирование книг, учёт выданных книг и штрафов." "FastAPI"
            notificationService = container "Notification Service" "Формирование и отправка email-уведомлений." "FastAPI"
            paymentService = container "Payment Service" "Создание и обработка платежей по штрафам." "FastAPI"

            // Базы данных
            authDb = container "Auth DB" "Учетные записи, хеши паролей, роли, сессии." "PostgreSQL"
            catalogDb = container "Catalog DB" "Данные о книгах и их доступности." "PostgreSQL"
            readerDb = container "Reader DB" "Профили читателей, wishlist, прочитанные книги." "PostgreSQL"
            circulationDb = container "Circulation DB" "Выдачи, возвраты, резервы и штрафы." "PostgreSQL"

            // Пользователи -> Web
            guest -> webApp "Ищет книги, просматривает карточки книг и регистрируется" "HTTPS"
            reader -> webApp "Использует личный кабинет читателя" "HTTPS"
            librarian -> webApp "Использует интерфейс управления библиотекой" "HTTPS"

            // Web -> Gateway
            webApp -> apiGateway "Вызывает API" "HTTPS/REST"

            // Gateway -> Services
            apiGateway -> authService "API аутентификации (/auth/*)" "HTTPS/REST"
            apiGateway -> catalogService "API каталога (/books/*)" "HTTPS/REST"
            apiGateway -> readerService "API читателей (/readers/*, /users/*)" "HTTPS/REST"
            apiGateway -> circulationService "API выдач, возвратов, резервов и штрафов (/circulation/*)" "HTTPS/REST"
            apiGateway -> paymentService "API оплаты штрафов (/payments/*)" "HTTPS/REST"

            // Services -> DB
            authService -> authDb "Данные аутентификации" "SQL"
            catalogService -> catalogDb "Данные книг" "SQL"
            readerService -> readerDb "Данные читателей" "SQL"
            circulationService -> circulationDb "Данные выдач, возвратов, резервов и штрафов" "SQL"

            // Межсервисные взаимодействия
            circulationService -> readerService "Проверка существования читателя" "HTTPS/REST"
            circulationService -> catalogService "Проверка доступности книги и обновление её статуса" "HTTPS/REST"
            paymentService -> circulationService "Получение информации о штрафе и обновление его статуса" "HTTPS/REST"
            circulationService -> notificationService "Инициирует уведомления о выдаче, возврате, резерве и штрафе" "HTTPS/REST"
            authService -> notificationService "Инициирует уведомление о регистрации" "HTTPS/REST"
            paymentService -> notificationService "Инициирует уведомление об успешной оплате штрафа" "HTTPS/REST"

            // Интеграции с внешними системами
            notificationService -> emailService "Отправка email-уведомлений" "HTTPS API"
            paymentService -> paymentSystem "Создание и подтверждение платежа" "HTTPS API"
        }
    }

    views {
        systemContext librarySystem "C1-SystemContext" {
            include guest
            include reader
            include librarian
            include librarySystem
            include emailService
            include paymentSystem
            autolayout lr
            title "C1 – Контекст системы: Система управления библиотекой"
            description "Гость, читатель и библиотекарь взаимодействуют с веб-системой библиотеки. Система интегрируется с email-сервисом и внешней платёжной системой."
        }

        container librarySystem "C2-Containers" {
            include *
            autolayout lr
            title "C2 – Диаграмма контейнеров: Система управления библиотекой"
            description "Контейнеры системы включают веб-клиент, API Gateway, доменные backend-сервисы и базы данных. Отдельные сервисы отвечают за аутентификацию, каталог, читателей, библиотечную выдачу, уведомления и оплату штрафов."
        }

        dynamic librarySystem "D1-PayFine" {
            title "D1 – dynamic: оплата штрафа читателем"
            description "Читатель инициирует оплату штрафа через веб-приложение. Payment Service получает данные о штрафе, создаёт платёж во внешней платёжной системе, а после успешной оплаты обновляет статус штрафа и инициирует уведомление."

            reader -> webApp "Открывает список штрафов и нажимает «Оплатить»"
            webApp -> apiGateway "POST /payments/fines/{fineId}" "HTTPS/REST"
            apiGateway -> paymentService "Маршрутизация запроса оплаты штрафа" "HTTPS/REST"
            paymentService -> circulationService "Получить информацию о штрафе {fineId}" "HTTPS/REST"
            circulationService -> paymentService "Сумма и статус штрафа" "HTTPS/REST"
            paymentService -> paymentSystem "Создать платёж" "HTTPS API"
            paymentSystem -> paymentService "Платёж успешно выполнен" "HTTPS API"
            paymentService -> circulationService "Обновить статус штрафа на Paid" "HTTPS/REST"
            paymentService -> notificationService "Отправить подтверждение оплаты" "HTTPS/REST"
            notificationService -> emailService "Email о подтверждении оплаты штрафа" "HTTPS API"
            paymentService -> apiGateway "200 OK" "HTTPS/REST"
            apiGateway -> webApp "200 OK" "HTTPS/REST"

            autolayout lr
        }

        dynamic librarySystem "D2-IssueBook" {
            title "D2 – dynamic: выдача книги читателю"
            description "Библиотекарь оформляет выдачу книги читателю. Circulation Service проверяет существование читателя, доступность книги, сохраняет запись выдачи и инициирует email-уведомление."

            librarian -> webApp "Открывает форму выдачи книги и вводит readerId, bookId"
            webApp -> apiGateway "POST /circulation/loans {readerId, bookId}" "HTTPS/REST"
            apiGateway -> circulationService "Маршрутизация запроса выдачи" "HTTPS/REST"
            circulationService -> readerService "Проверить существование читателя {readerId}" "HTTPS/REST"
            readerService -> circulationService "Читатель найден" "HTTPS/REST"
            circulationService -> catalogService "Проверить доступность книги {bookId}" "HTTPS/REST"
            catalogService -> circulationService "Книга доступна" "HTTPS/REST"
            circulationService -> circulationDb "INSERT loan" "SQL"
            circulationService -> catalogService "Обновить статус книги на Issued" "HTTPS/REST"
            circulationService -> notificationService "Отправить уведомление о выдаче книги" "HTTPS/REST"
            notificationService -> emailService "Email о выдаче книги и сроке возврата" "HTTPS API"
            circulationService -> apiGateway "201 Created {loanId}" "HTTPS/REST"
            apiGateway -> webApp "201 Created {loanId}" "HTTPS/REST"

            autolayout lr
        }
        
    }
}
-- ============================================
-- База даних: Облік конференцій
-- Практична 3 — структура таблиць і зв'язки
-- ============================================

CREATE DATABASE IF NOT EXISTS konf_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE konf_db;

-- Таблиця: Кафедри
CREATE TABLE IF NOT EXISTS kafedry (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nazva VARCHAR(200) NOT NULL,
    instytut VARCHAR(200)
);

-- Таблиця: Місця проживання
CREATE TABLE IF NOT EXISTS mistsia (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nazva VARCHAR(200) NOT NULL,
    adresa VARCHAR(300),
    cina_za_dobu DECIMAL(8,2)
);

-- Таблиця: Конференції
CREATE TABLE IF NOT EXISTS konferencii (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nazva VARCHAR(300) NOT NULL,
    data_pochatku DATE NOT NULL,
    data_kinczia DATE NOT NULL,
    mistse_provedennia VARCHAR(300),
    kafedra_id INT,
    FOREIGN KEY (kafedra_id) REFERENCES kafedry(id) ON DELETE SET NULL
);

-- Таблиця: Учасники (з авторизацією)
CREATE TABLE IF NOT EXISTS uchasnyky (
    id INT AUTO_INCREMENT PRIMARY KEY,
    prizvyshe VARCHAR(100) NOT NULL,
    imia VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    login VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    prava VARCHAR(20) DEFAULT 'user',
    kafedra_id INT,
    mistse_id INT,
    FOREIGN KEY (kafedra_id) REFERENCES kafedry(id) ON DELETE SET NULL,
    FOREIGN KEY (mistse_id) REFERENCES mistsia(id) ON DELETE SET NULL
);

-- Таблиця: Участь у конференціях (зв'язок M:M)
CREATE TABLE IF NOT EXISTS uchast (
    id INT AUTO_INCREMENT PRIMARY KEY,
    uchasnyk_id INT NOT NULL,
    konferencia_id INT NOT NULL,
    data_reestratsii DATE DEFAULT (CURRENT_DATE),
    FOREIGN KEY (uchasnyk_id) REFERENCES uchasnyky(id) ON DELETE CASCADE,
    FOREIGN KEY (konferencia_id) REFERENCES konferencii(id) ON DELETE CASCADE
);

-- ============================================
-- Тестові дані
-- ============================================

INSERT INTO kafedry (nazva, instytut) VALUES
('Кафедра економічної кібернетики', 'ННІБЕМ'),
('Кафедра інформаційних технологій', 'ННІ ФЕМ'),
('Кафедра математики', 'ННІ ФЕМ'),
('Кафедра комп\'ютерних наук', 'ННІБЕМ'),
('Кафедра менеджменту', 'ННІБЕМ'),
('Кафедра фізики', 'ННІ ФЕМ'),
('Кафедра хімії', 'ННІ ФЕМ'),
('Кафедра біології', 'ННІ БМТ');

INSERT INTO mistsia (nazva, adresa, cina_za_dobu) VALUES
('Готель "Україна"', 'вул. Соборна, 12, Суми', 850.00),
('Готель "Академічний"', 'вул. Університетська, 3, Суми', 650.00),
('Гуртожиток №5 СумДУ', 'вул. Харківська, 22, Суми', 200.00),
('Готель "Reikartz Sumy"', 'вул. Замостянська, 8, Суми', 1200.00),
('Хостел "CityHub"', 'вул. Петропавлівська, 66, Суми', 350.00),
('Готель "Парк-готель"', 'вул. Садова, 44, Суми', 950.00);

INSERT INTO konferencii (nazva, data_pochatku, data_kinczia, mistse_provedennia, kafedra_id) VALUES
('Інформаційні технології в економіці', '2025-03-10', '2025-03-12', 'Корпус А СумДУ, ауд. 101', 1),
('Сучасні методи аналізу даних', '2025-04-05', '2025-04-06', 'Корпус Б СумДУ, ауд. 201', 2),
('Математичне моделювання', '2025-04-20', '2025-04-22', 'Корпус В СумДУ, ауд. 305', 3),
('Штучний інтелект та машинне навчання', '2025-05-15', '2025-05-17', 'Актова зала СумДУ', 4),
('Менеджмент в умовах невизначеності', '2025-05-28', '2025-05-29', 'Корпус А СумДУ, ауд. 210', 5),
('Квантові обчислення', '2025-06-10', '2025-06-12', 'Корпус Б СумДУ, ауд. 404', 6),
('Зелена хімія', '2025-06-25', '2025-06-26', 'Хімічний корпус СумДУ', 7),
('Біотехнології майбутнього', '2025-09-15', '2025-09-17', 'Медичний корпус СумДУ', 8),
('Кіберзахист інформаційних систем', '2025-10-05', '2025-10-07', 'Актова зала СумДУ', 4),
('Економіка та цифровізація', '2025-10-20', '2025-10-21', 'Корпус А СумДУ, ауд. 101', 1);

-- Пароль для admin: admin123 (bcrypt hash)
-- Пароль для user1: user123
INSERT INTO uchasnyky (prizvyshe, imia, email, login, password, prava, kafedra_id, mistse_id) VALUES
('Адміністратор', 'Системний', 'admin@sumdu.edu.ua', 'admin', 'b$10$52G/X4CrOqLZ3uHmLjdn.e8q4yB7dBaI2Gp74Bx3MohVYfdFVJ12W', 'admin', 1, 1),
('Іванenko', 'Олег', 'ivanen@sumdu.edu.ua', 'ivanen', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 2, 2),
('Петренko', 'Марія', 'petren@sumdu.edu.ua', 'petren', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 3, 3),
('Сидоренko', 'Андрій', 'sydor@sumdu.edu.ua', 'sydor', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 1, 4),
('Коваленко', 'Юлія', 'koval@sumdu.edu.ua', 'koval', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 4, 5),
('Мельниченко', 'Дмитро', 'meln@sumdu.edu.ua', 'meln', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 5, 2),
('Бондаренко', 'Наталія', 'bond@sumdu.edu.ua', 'bond', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 2, 1),
('Тимченко', 'Василь', 'tymch@sumdu.edu.ua', 'tymch', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 6, 3),
('Харченко', 'Ольга', 'kharch@sumdu.edu.ua', 'kharch', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 7, 6),
('Щебетун', 'Роман', 'shcheb@sumdu.edu.ua', 'shcheb', 'b$10$HN4Es5Or019XE8mSTqpcse1sSs8kljeGMOL839GTR85TCa1vyUJ0m', 'user', 1, 2);

INSERT INTO uchast (uchasnyk_id, konferencia_id) VALUES
(1,1),(1,4),(1,9),
(2,1),(2,2),(2,3),
(3,2),(3,3),(3,6),
(4,1),(4,5),(4,10),
(5,4),(5,9),(5,3),
(6,5),(6,10),
(7,1),(7,2),(7,7),
(8,6),(8,4),
(9,7),(9,8),
(10,1),(10,4),(10,9),(10,10);

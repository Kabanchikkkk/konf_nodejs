const express = require('express');
const { engine } = require('express-handlebars');
const mysql = require('mysql2/promise');
const session = require('express-session');
const cookieParser = require('cookie-parser');
const bcrypt = require('bcryptjs');
const path = require('path');

const app = express();

// ── DB pool ──────────────────────────────────────────────────
const pool = mysql.createPool({
    host: 'localhost',
    user: 'root',
    password: '',          // свій пароль якщо є
    database: 'konf_db',
    waitForConnections: true,
    connectionLimit: 10
});

// ── Handlebars ───────────────────────────────────────────────
app.engine('hbs', engine({
    extname: '.hbs',
    defaultLayout: 'main',
    layoutsDir: path.join(__dirname, 'views/layouts'),
    partialsDir: path.join(__dirname, 'views/partials'),
    helpers: {
        eq: (a, b) => a === b,
        inc: (n) => n + 1
    }
}));
app.set('view engine', 'hbs');
app.set('views', path.join(__dirname, 'views'));

// ── Middleware ───────────────────────────────────────────────
app.use(express.static(path.join(__dirname, 'public')));
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(cookieParser());
app.use(session({
    secret: 'konf-secret-key-2025',
    resave: false,
    saveUninitialized: false,
    cookie: { maxAge: 1000 * 60 * 60 * 2 }
}));

// Передаємо user у всі шаблони
app.use((req, res, next) => {
    res.locals.user = req.session.user || null;
    res.locals.isAdmin = req.session.user?.prava === 'admin';
    next();
});

// ── Auth middleware ──────────────────────────────────────────
const requireAuth = (req, res, next) => {
    if (!req.session.user) return res.redirect('/login');
    next();
};
const requireAdmin = (req, res, next) => {
    if (!req.session.user) return res.redirect('/login');
    if (req.session.user.prava !== 'admin') return res.redirect('/');
    next();
};

// ════════════════════════════════════════════════════════════
// МАРШРУТИ
// ════════════════════════════════════════════════════════════

// ── Головна ─────────────────────────────────────────────────
app.get('/', async (req, res) => {
    const [konf] = await pool.query(
        'SELECT k.*, kaf.nazva as kafedra FROM konferencii k LEFT JOIN kafedry kaf ON k.kafedra_id = kaf.id ORDER BY k.data_pochatku DESC'
    );
    res.render('index', { title: 'Конференції', konferencii: konf });
});

// ── Конференції ──────────────────────────────────────────────
app.get('/konferencii', async (req, res) => {
    const [konf] = await pool.query(
        `SELECT k.*, kaf.nazva as kafedra,
         COUNT(u.id) as kilkist
         FROM konferencii k
         LEFT JOIN kafedry kaf ON k.kafedra_id = kaf.id
         LEFT JOIN uchast u ON u.konferencia_id = k.id
         GROUP BY k.id
         ORDER BY k.data_pochatku DESC`
    );
    res.render('konferencii', { title: 'Список конференцій', konferencii: konf });
});

// ── Кафедри (тільки авторизовані) ───────────────────────────
app.get('/kafedry', requireAuth, async (req, res) => {
    const [kafedry] = await pool.query(
        `SELECT kaf.*, COUNT(k.id) as kilkist_konf
         FROM kafedry kaf
         LEFT JOIN konferencii k ON k.kafedra_id = kaf.id
         GROUP BY kaf.id ORDER BY kilkist_konf DESC`
    );
    res.render('kafedry', { title: 'Кафедри', kafedry });
});

// ── Рейтинг конференцій ──────────────────────────────────────
app.get('/konf_top', requireAuth, async (req, res) => {
    const [top] = await pool.query(
        `SELECT k.nazva, k.data_pochatku, k.mistse_provedennia,
         COUNT(u.id) as kilkist
         FROM konferencii k
         LEFT JOIN uchast u ON u.konferencia_id = k.id
         GROUP BY k.id
         ORDER BY kilkist DESC
         LIMIT 10`
    );
    res.render('konf_top', { title: 'Рейтинг конференцій', top });
});

// ── Рейтинг кафедр ───────────────────────────────────────────
app.get('/kafedry_top', requireAuth, async (req, res) => {
    const [top] = await pool.query(
        `SELECT kaf.nazva, kaf.instytut,
         COUNT(k.id) as kilkist
         FROM kafedry kaf
         LEFT JOIN konferencii k ON k.kafedra_id = kaf.id
         GROUP BY kaf.id
         ORDER BY kilkist DESC
         LIMIT 10`
    );
    res.render('kafedry_top', { title: 'Рейтинг кафедр', top });
});

// ── Рейтинг місць проживання ─────────────────────────────────
app.get('/mistsia_top', requireAuth, async (req, res) => {
    const [top] = await pool.query(
        `SELECT m.nazva, m.adresa, m.cina_za_dobu,
         COUNT(u.id) as kilkist
         FROM mistsia m
         LEFT JOIN uchasnyky u ON u.mistse_id = m.id
         GROUP BY m.id
         ORDER BY kilkist DESC
         LIMIT 10`
    );
    res.render('mistsia_top', { title: 'Рейтинг місць проживання', top });
});

// ── Учасники (тільки admin) ──────────────────────────────────
app.get('/uchasnyky', requireAdmin, async (req, res) => {
    const [uchasnyky] = await pool.query(
        `SELECT u.*, kaf.nazva as kafedra, m.nazva as mistse
         FROM uchasnyky u
         LEFT JOIN kafedry kaf ON u.kafedra_id = kaf.id
         LEFT JOIN mistsia m ON u.mistse_id = m.id
         ORDER BY u.prizvyshe`
    );
    res.render('uchasnyky', { title: 'Учасники', uchasnyky });
});

// ── Login ────────────────────────────────────────────────────
app.get('/login', (req, res) => {
    if (req.session.user) return res.redirect('/');
    res.render('login', { title: 'Вхід', layout: 'auth' });
});

app.post('/login', async (req, res) => {
    const { login, password } = req.body;
    const [[user]] = await pool.query(
        'SELECT * FROM uchasnyky WHERE login = ?', [login]
    );
    if (!user || !bcrypt.compareSync(password, user.password)) {
        return res.render('login', {
            title: 'Вхід', layout: 'auth',
            error: 'Невірний логін або пароль'
        });
    }
    req.session.user = {
        id: user.id,
        imia: user.imia,
        prizvyshe: user.prizvyshe,
        login: user.login,
        prava: user.prava
    };
    res.redirect('/');
});

// ── Logout ───────────────────────────────────────────────────
app.get('/logout', (req, res) => {
    req.session.destroy();
    res.redirect('/login');
});

// ════════════════════════════════════════════════════════════
// CRUD для конференцій (тільки admin)
// ════════════════════════════════════════════════════════════
app.get('/konferencii/create', requireAdmin, async (req, res) => {
    const [kafedry] = await pool.query('SELECT * FROM kafedry ORDER BY nazva');
    res.render('konf_form', { title: 'Нова конференція', kafedry });
});

app.post('/konferencii/create', requireAdmin, async (req, res) => {
    const { nazva, data_pochatku, data_kinczia, mistse_provedennia, kafedra_id } = req.body;
    await pool.query(
        'INSERT INTO konferencii (nazva, data_pochatku, data_kinczia, mistse_provedennia, kafedra_id) VALUES (?,?,?,?,?)',
        [nazva, data_pochatku, data_kinczia, mistse_provedennia, kafedra_id || null]
    );
    res.redirect('/konferencii');
});

app.get('/konferencii/delete/:id', requireAdmin, async (req, res) => {
    await pool.query('DELETE FROM konferencii WHERE id = ?', [req.params.id]);
    res.redirect('/konferencii');
});

// ── Start ────────────────────────────────────────────────────
app.listen(3000, () => {
    console.log('Сервер запущено: http://localhost:3000');
});

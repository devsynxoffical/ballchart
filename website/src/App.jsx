import React from 'react';
import { BrowserRouter, Link, Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { APP_STORE_URL, NAME, PLAY_STORE_URL } from './brand';
import privacy from './content/privacy.md?raw';
import support from './content/support.md?raw';
import terms from './content/terms.md?raw';
import board from './assets/screen-board.png';
import home from './assets/screen-home.png';
import player from './assets/screen-player.png';

const features = [
    ['Draw the play, then run it', 'Place five on five, add passes, cuts and screens and watch the play move. Save it, share it as a PDF or send it to your team.'],
    ['Say it instead of drawing it', 'Tell the board what happens next and it moves the players. Speech is turned into text on the phone.'],
    ['Keep practice on the clock', 'Shot clock, scoreboard and drill intervals on one screen.'],
    ['See how players develop', 'Skill ratings, training tasks and monthly reports that players can read themselves.'],
    ['Every team in one academy', 'Directors add teams, coaches and players. Everybody sees what belongs to their role.'],
    ['Talk where the team is', 'Team chats and direct messages with voice notes. Messages can be reported and people blocked.'],
];

const Court = () => (
    <svg className="court" viewBox="0 0 600 560" aria-hidden="true">
        <g fill="none" stroke="currentColor" strokeWidth="2">
            <path d="M0 1H600M30 0V140A270 270 0 0 0 570 140V0M210 0V230H390V0M240 48H360" />
            <circle cx="300" cy="64" r="15" />
            <path d="M210 230A90 90 0 0 0 390 230" />
            <path d="M210 230A90 90 0 0 1 390 230" strokeDasharray="12 12" />
        </g>
        <path className="route" d="M300 400C360 340 470 330 500 210" />
        {[[300, 400], [95, 300], [500, 210], [170, 150], [420, 120]].map(([x, y], i) => (
            <g key={i} className={i ? 'dot' : 'dot ball'}>
                <circle cx={x} cy={y} r="21" />
                <text x={x} y={y + 7}>{i + 1}</text>
            </g>
        ))}
    </svg>
);

const Home = () => (
    <main>
        <section className="hero">
            <div>
                <h1>Your playbook, your practice, your five.</h1>
                <p>{NAME} is the app for basketball academies. Coaches draw plays and run practice, players see their training, and directors keep every team together.</p>
                <div className="stores">
                    {APP_STORE_URL && <a className="btn" href={APP_STORE_URL}>App Store</a>}
                    {PLAY_STORE_URL && <a className="btn" href={PLAY_STORE_URL}>Google Play</a>}
                    {!APP_STORE_URL && !PLAY_STORE_URL && <span className="soon">Coming soon to iPhone and Android</span>}
                </div>
            </div>
            <Court />
        </section>
        <section className="shots">
            {[[home, 'Coach home screen'], [board, 'Play board'], [player, 'Player home screen in dark mode']].map(([src, alt]) => (
                <img key={alt} src={src} alt={alt} loading="lazy" />
            ))}
        </section>
        <section className="features">
            {features.map(([title, text]) => (
                <article key={title}>
                    <h2>{title}</h2>
                    <p>{text}</p>
                </article>
            ))}
        </section>
    </main>
);

const inline = (text) => text.split(/\*\*(.+?)\*\*/).map((part, i) => (i % 2 ? <strong key={i}>{part}</strong> : part));

// Reads the small part of Markdown the pages in src/content use.
const Page = ({ text }) => (
    <main className="page">
        {text.trim().split(/\n\n+/).map((block, i) => {
            if (block.startsWith('## ')) return <h2 key={i}>{block.slice(3)}</h2>;
            if (block.startsWith('# ')) return <h1 key={i}>{block.slice(2)}</h1>;
            if (block.startsWith('- ')) return <ul key={i}>{block.split('\n').map((l) => <li key={l}>{inline(l.slice(2))}</li>)}</ul>;
            return <p key={i}>{inline(block)}</p>;
        })}
    </main>
);

const ScrollTop = () => {
    const { pathname } = useLocation();
    React.useEffect(() => window.scrollTo(0, 0), [pathname]);
    return null;
};

export default function App() {
    return (
        <BrowserRouter>
            <ScrollTop />
            <header>
                <Link to="/" className="logo"><img src="/favicon.png" alt="" />{NAME}</Link>
                <Link to="/support">Support</Link>
            </header>
            <Routes>
                <Route path="/" element={<Home />} />
                <Route path="/privacy-policy" element={<Page text={privacy} />} />
                <Route path="/terms-of-service" element={<Page text={terms} />} />
                <Route path="/support" element={<Page text={support} />} />
                <Route path="*" element={<Navigate to="/" replace />} />
            </Routes>
            <footer>
                <span>© {new Date().getFullYear()} {NAME}</span>
                <nav>
                    <Link to="/privacy-policy">Privacy</Link>
                    <Link to="/terms-of-service">Terms</Link>
                    <Link to="/support">Support</Link>
                </nav>
            </footer>
        </BrowserRouter>
    );
}

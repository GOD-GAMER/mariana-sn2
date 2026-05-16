import { NavLink, Route, Routes, Navigate } from "react-router-dom";
import { Compass, Layers, Boxes, RefreshCw, Settings as SettingsIcon, Wand2 } from "lucide-react";
import Discover from "./pages/Discover";
import Browse from "./pages/Browse";
import Installed from "./pages/Installed";
import Updates from "./pages/Updates";
import Settings from "./pages/Settings";
import ScaffoldMod from "./pages/ScaffoldMod";
import InstallPathBanner from "./components/InstallPathBanner";
import ToastHost from "./components/ToastHost";

const NAV = [
  { to: "/discover", label: "Discover",  icon: Compass },
  { to: "/browse",   label: "Browse",    icon: Layers },
  { to: "/installed",label: "Installed", icon: Boxes },
  { to: "/updates",  label: "Updates",   icon: RefreshCw },
  { to: "/scaffold", label: "New Mod",   icon: Wand2 },
  { to: "/settings", label: "Settings",  icon: SettingsIcon },
];

export default function App() {
  return (
    <div className="h-full flex flex-col">
      <header className="px-6 py-4 border-b border-abyss-800/60 flex items-center justify-between">
        <div className="flex items-center gap-3">
          <div className="h-8 w-8 rounded-md bg-gradient-to-br from-abyss-400 to-coral-500 shadow-glow" />
          <div>
            <div className="font-semibold text-lg leading-none">Mariana</div>
            <div className="text-xs text-abyss-300">Mod Manager for Subnautica 2</div>
          </div>
        </div>
        <span className="pill">v0.1.0</span>
      </header>

      <div className="flex flex-1 min-h-0">
        <nav className="w-56 shrink-0 border-r border-abyss-800/60 p-3 space-y-1">
          {NAV.map(({ to, label, icon: Icon }) => (
            <NavLink
              key={to}
              to={to}
              className={({ isActive }) =>
                `flex items-center gap-3 rounded-lg px-3 py-2 text-sm transition-colors ${
                  isActive
                    ? "bg-abyss-800/80 text-white shadow-glow"
                    : "text-abyss-200 hover:bg-abyss-800/50"
                }`
              }
            >
              <Icon className="h-4 w-4" />
              <span>{label}</span>
            </NavLink>
          ))}
        </nav>

        <main className="flex-1 overflow-y-auto">
          <InstallPathBanner />
          <Routes>
            <Route path="/" element={<Navigate to="/discover" replace />} />
            <Route path="/discover"  element={<Discover />} />
            <Route path="/browse"    element={<Browse />} />
            <Route path="/installed" element={<Installed />} />
            <Route path="/updates"   element={<Updates />} />
            <Route path="/scaffold"  element={<ScaffoldMod />} />
            <Route path="/settings"  element={<Settings />} />
          </Routes>
        </main>
      </div>

      <ToastHost />
    </div>
  );
}

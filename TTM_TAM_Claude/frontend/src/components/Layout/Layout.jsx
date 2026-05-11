import Sidebar from './Sidebar';
import Topbar from './Topbar';

export default function Layout({ children, title, subtitle, actions }) {
  return (
    <div className="flex min-h-screen">
      <Sidebar />
      <main className="flex-1 min-w-0">
        <Topbar title={title} subtitle={subtitle} actions={actions} />
        <div className="px-10 py-8 animate-fade-in">
          {children}
        </div>
      </main>
    </div>
  );
}

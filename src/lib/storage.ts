import { Todo } from '@/types/todo';

const STORAGE_KEY = 'todo_app_items';

/**
 * Tauri 데스크톱 환경인지 확인하는 함수
 */
function isTauri(): boolean {
  return typeof window !== 'undefined' && '__TAURI_INTERNALS__' in window;
}

/**
 * SQLite 데이터베이스 인스턴스 가져오기 (Tauri 환경 전용)
 */
let dbPromise: Promise<any> | null = null;

async function getDatabase() {
  if (!isTauri()) return null;
  if (!dbPromise) {
    dbPromise = (async () => {
      try {
        const Database = (await import('@tauri-apps/plugin-sql')).default;
        const db = await Database.load('sqlite:todos.db');
        // 할 일 테이블 초기화
        await db.execute(`
          CREATE TABLE IF NOT EXISTS todos (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            completed INTEGER NOT NULL DEFAULT 0,
            createdAt INTEGER NOT NULL
          );
        `);
        return db;
      } catch (err) {
        console.warn('SQLite 연결 실패, 로컬 저장소로 대체합니다:', err);
        return null;
      }
    })();
  }
  return dbPromise;
}

/**
 * 할 일 목록 불러오기 (loadTodos)
 */
export async function getTodos(): Promise<Todo[]> {
  const db = await getDatabase();
  if (db) {
    try {
      const rows: any[] = await db.select(
        'SELECT id, title, completed, createdAt FROM todos ORDER BY createdAt DESC'
      );
      return rows.map((r) => ({
        id: r.id,
        title: r.title,
        completed: Boolean(r.completed),
        createdAt: Number(r.createdAt),
      }));
    } catch (e) {
      console.error('SQLite 조회 오류:', e);
    }
  }

  // 브라우저 로컬 저장소 fallback
  if (typeof window === 'undefined') return [];
  try {
    const data = localStorage.getItem(STORAGE_KEY);
    return data ? (JSON.parse(data) as Todo[]) : [];
  } catch (error) {
    console.error('로컬 저장소 조회 오류:', error);
    return [];
  }
}

/**
 * 새 할 일 추가하기 (addTodo)
 */
export async function addTodo(title: string): Promise<Todo> {
  const newTodo: Todo = {
    id: Date.now().toString() + '-' + Math.random().toString(36).substring(2, 9),
    title: title.trim(),
    completed: false,
    createdAt: Date.now(),
  };

  const db = await getDatabase();
  if (db) {
    try {
      await db.execute(
        'INSERT INTO todos (id, title, completed, createdAt) VALUES ($1, $2, $3, $4)',
        [newTodo.id, newTodo.title, newTodo.completed ? 1 : 0, newTodo.createdAt]
      );
      return newTodo;
    } catch (e) {
      console.error('SQLite 추가 오류:', e);
    }
  }

  // 브라우저 로컬 저장소 fallback
  const todos = await getTodos();
  const updated = [newTodo, ...todos];
  if (typeof window !== 'undefined') {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(updated));
  }
  return newTodo;
}

/**
 * 할 일 완료 여부 토글하기 (toggleTodo)
 */
export async function toggleTodo(id: string): Promise<Todo[]> {
  const todos = await getTodos();
  const target = todos.find((t) => t.id === id);
  if (!target) return todos;

  const nextCompleted = !target.completed;
  const db = await getDatabase();
  if (db) {
    try {
      await db.execute('UPDATE todos SET completed = $1 WHERE id = $2', [
        nextCompleted ? 1 : 0,
        id,
      ]);
      return todos.map((t) => (t.id === id ? { ...t, completed: nextCompleted } : t));
    } catch (e) {
      console.error('SQLite 업데이트 오류:', e);
    }
  }

  // 브라우저 로컬 저장소 fallback
  const updated = todos.map((t) =>
    t.id === id ? { ...t, completed: nextCompleted } : t
  );
  if (typeof window !== 'undefined') {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(updated));
  }
  return updated;
}

/**
 * 할 일 삭제하기 (deleteTodo)
 */
export async function deleteTodo(id: string): Promise<Todo[]> {
  const db = await getDatabase();
  if (db) {
    try {
      await db.execute('DELETE FROM todos WHERE id = $1', [id]);
    } catch (e) {
      console.error('SQLite 삭제 오류:', e);
    }
  }

  const todos = await getTodos();
  const updated = todos.filter((t) => t.id !== id);
  if (typeof window !== 'undefined') {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(updated));
  }
  return updated;
}

/**
 * 완료된 모든 할 일 정리하기 (clearCompleted)
 */
export async function clearCompleted(): Promise<Todo[]> {
  const db = await getDatabase();
  if (db) {
    try {
      await db.execute('DELETE FROM todos WHERE completed = 1');
    } catch (e) {
      console.error('SQLite 일괄 삭제 오류:', e);
    }
  }

  const todos = await getTodos();
  const updated = todos.filter((t) => !t.completed);
  if (typeof window !== 'undefined') {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(updated));
  }
  return updated;
}

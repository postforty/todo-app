'use client';

import React, { useState, useEffect } from 'react';
import { Todo, FilterStatus } from '@/types/todo';
import {
  getTodos,
  addTodo as storageAddTodo,
  toggleTodo as storageToggleTodo,
  deleteTodo as storageDeleteTodo,
  clearCompleted as storageClearCompleted,
} from '@/lib/storage';
import TodoHeader from '@/components/TodoHeader';
import TodoInput from '@/components/TodoInput';
import TodoFilter from '@/components/TodoFilter';
import TodoItem from '@/components/TodoItem';
import { Inbox } from 'lucide-react';

export default function Home() {
  const [todos, setTodos] = useState<Todo[]>([]);
  const [filter, setFilter] = useState<FilterStatus>('all');
  const [isLoaded, setIsLoaded] = useState(false);

  // 초기 저장소 데이터 불러오기
  useEffect(() => {
    async function loadInitialData() {
      const data = await getTodos();
      setTodos(data);
      setIsLoaded(true);
    }
    loadInitialData();
  }, []);

  // 할 일 추가
  const handleAddTodo = async (title: string) => {
    const newTodo = await storageAddTodo(title);
    setTodos((prev) => [newTodo, ...prev]);
  };

  // 완료 여부 변경
  const handleToggleTodo = async (id: string) => {
    const updated = await storageToggleTodo(id);
    setTodos(updated);
  };

  // 삭제
  const handleDeleteTodo = async (id: string) => {
    const updated = await storageDeleteTodo(id);
    setTodos(updated);
  };

  // 완료 목록 일괄 삭제
  const handleClearCompleted = async () => {
    const updated = await storageClearCompleted();
    setTodos(updated);
  };

  // 필터링 적용된 목록
  const filteredTodos = todos.filter((todo) => {
    if (filter === 'active') return !todo.completed;
    if (filter === 'completed') return todo.completed;
    return true;
  });

  const totalCount = todos.length;
  const completedCount = todos.filter((t) => t.completed).length;

  return (
    <main className="min-h-screen bg-gradient-to-br from-slate-50 via-gray-100 to-blue-50 py-10 px-4 sm:px-6">
      <div className="max-w-xl mx-auto bg-white/90 backdrop-blur-sm rounded-3xl shadow-xl shadow-slate-200/50 border border-white/50 p-6 sm:p-8">
        {/* 상단 헤더 */}
        <TodoHeader totalCount={totalCount} completedCount={completedCount} />

        {/* 할 일 입력창 */}
        <TodoInput onAdd={handleAddTodo} />

        {/* 필터 탭 */}
        {totalCount > 0 && (
          <TodoFilter
            currentFilter={filter}
            onChangeFilter={setFilter}
            hasCompleted={completedCount > 0}
            onClearCompleted={handleClearCompleted}
          />
        )}

        {/* 할 일 목록 */}
        {isLoaded ? (
          filteredTodos.length > 0 ? (
            <ul className="divide-y-0">
              {filteredTodos.map((todo) => (
                <TodoItem
                  key={todo.id}
                  todo={todo}
                  onToggle={handleToggleTodo}
                  onDelete={handleDeleteTodo}
                />
              ))}
            </ul>
          ) : (
            <div className="py-14 text-center">
              <div className="w-12 h-12 bg-gray-50 text-gray-400 rounded-full flex items-center justify-center mx-auto mb-3">
                <Inbox className="w-6 h-6" />
              </div>
              <p className="text-gray-500 font-medium text-sm">
                {filter === 'completed'
                  ? '완료된 할 일이 없습니다.'
                  : filter === 'active'
                  ? '진행 중인 할 일이 없습니다. 모두 끝마쳤어요!'
                  : '등록된 할 일이 없습니다. 새 할 일을 적어보세요!'}
              </p>
            </div>
          )
        ) : (
          <div className="py-12 text-center text-sm text-gray-400">
            데이터를 불러오는 중입니다...
          </div>
        )}
      </div>
    </main>
  );
}

import { create } from 'zustand';
import type { UploadTask } from '@/types';

interface UploadState {
  tasks: Map<string, UploadTask>;
  addTask: (task: UploadTask) => void;
  updateTask: (id: string, updates: Partial<UploadTask>) => void;
  removeTask: (id: string) => void;
  getTask: (id: string) => UploadTask | undefined;
  getActiveTasks: () => UploadTask[];
  getCompletedTasks: () => UploadTask[];
  clearCompleted: () => void;
}

export const useUploadStore = create<UploadState>((set, get) => ({
  tasks: new Map(),

  addTask: (task) => {
    set((state) => {
      const newTasks = new Map(state.tasks);
      newTasks.set(task.id, task);
      return { tasks: newTasks };
    });
  },

  updateTask: (id, updates) => {
    set((state) => {
      const newTasks = new Map(state.tasks);
      const task = newTasks.get(id);
      if (task) {
        newTasks.set(id, { ...task, ...updates });
      }
      return { tasks: newTasks };
    });
  },

  removeTask: (id) => {
    set((state) => {
      const newTasks = new Map(state.tasks);
      newTasks.delete(id);
      return { tasks: newTasks };
    });
  },

  getTask: (id) => {
    return get().tasks.get(id);
  },

  getActiveTasks: () => {
    const tasks = Array.from(get().tasks.values());
    return tasks.filter(
      (t) => t.status === 'uploading' || t.status === 'pending'
    );
  },

  getCompletedTasks: () => {
    const tasks = Array.from(get().tasks.values());
    return tasks.filter((t) => t.status === 'completed');
  },

  clearCompleted: () => {
    set((state) => {
      const newTasks = new Map(
        Array.from(state.tasks.entries()).filter(
          ([_, task]) => task.status !== 'completed'
        )
      );
      return { tasks: newTasks };
    });
  },
}));

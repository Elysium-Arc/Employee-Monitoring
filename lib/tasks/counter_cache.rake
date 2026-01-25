# frozen_string_literal: true

namespace :counter_cache do
  desc "Reset all counter caches"
  task reset_all: :environment do
    puts "Resetting counter caches..."

    print "Resetting Department counters..."
    Department.find_each do |d|
      Department.reset_counters(d.id, :users, :projects)
    end
    puts " done."

    print "Resetting Project counters..."
    Project.find_each do |p|
      Project.reset_counters(p.id, :tasks)
    end
    puts " done."

    print "Resetting Task counters..."
    Task.find_each do |t|
      Task.reset_counters(t.id, :task_time_entries)
    end
    puts " done."

    print "Resetting WorkSession counters..."
    WorkSession.find_each do |w|
      WorkSession.reset_counters(w.id, :screenshots, :work_breaks)
    end
    puts " done."

    print "Resetting User counters..."
    User.find_each do |u|
      User.reset_counters(u.id, :tasks)
    end
    puts " done."

    puts "All counter caches have been reset!"
  end

  desc "Reset Department counters"
  task reset_departments: :environment do
    Department.find_each do |d|
      Department.reset_counters(d.id, :users, :projects)
    end
    puts "Department counters reset."
  end

  desc "Reset Project counters"
  task reset_projects: :environment do
    Project.find_each do |p|
      Project.reset_counters(p.id, :tasks)
    end
    puts "Project counters reset."
  end

  desc "Reset Task counters"
  task reset_tasks: :environment do
    Task.find_each do |t|
      Task.reset_counters(t.id, :task_time_entries)
    end
    puts "Task counters reset."
  end

  desc "Reset WorkSession counters"
  task reset_work_sessions: :environment do
    WorkSession.find_each do |w|
      WorkSession.reset_counters(w.id, :screenshots, :work_breaks)
    end
    puts "WorkSession counters reset."
  end

  desc "Reset User counters"
  task reset_users: :environment do
    User.find_each do |u|
      User.reset_counters(u.id, :tasks)
    end
    puts "User counters reset."
  end
end

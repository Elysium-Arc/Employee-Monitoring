# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Seeding database..."

# Create Departments
puts "Creating departments..."
departments = [
  { name: "Engineering", description: "Software development and technical operations" },
  { name: "Design", description: "UI/UX design and creative services" },
  { name: "Marketing", description: "Marketing and communications" },
  { name: "Human Resources", description: "HR and people operations" },
  { name: "Sales", description: "Sales and business development" }
].map do |dept_attrs|
  Department.find_or_create_by!(name: dept_attrs[:name]) do |dept|
    dept.description = dept_attrs[:description]
  end
end

# Create Admin User
puts "Creating admin user..."
admin = User.find_or_create_by!(email: "admin@example.com") do |user|
  user.first_name = "Admin"
  user.last_name = "User"
  user.password = "password123"
  user.password_confirmation = "password123"
  user.role = :admin
  user.active = true
end

# Create Manager Users (one per department)
puts "Creating managers..."
managers = departments.map.with_index do |department, index|
  manager = User.find_or_create_by!(email: "manager#{index + 1}@example.com") do |user|
    user.first_name = [ "John", "Sarah", "Michael", "Emily", "David" ][index]
    user.last_name = [ "Smith", "Johnson", "Williams", "Brown", "Jones" ][index]
    user.password = "password123"
    user.password_confirmation = "password123"
    user.role = :manager
    user.department = department
    user.active = true
  end

  # Assign manager to department
  department.update!(manager: manager)
  manager
end

# Create Employee Users
puts "Creating employees..."
employees = []
employee_names = [
  [ "Alice", "Anderson" ], [ "Bob", "Baker" ], [ "Carol", "Clark" ],
  [ "Daniel", "Davis" ], [ "Eva", "Evans" ], [ "Frank", "Foster" ],
  [ "Grace", "Garcia" ], [ "Henry", "Harris" ], [ "Irene", "Ingram" ],
  [ "Jack", "Jackson" ], [ "Karen", "King" ], [ "Leo", "Lewis" ],
  [ "Maria", "Martinez" ], [ "Nathan", "Nelson" ], [ "Olivia", "Owen" ],
  [ "Peter", "Parker" ], [ "Quinn", "Quinn" ], [ "Rachel", "Roberts" ],
  [ "Steve", "Scott" ], [ "Tina", "Taylor" ]
]

employee_names.each_with_index do |(first_name, last_name), index|
  department = departments[index % departments.length]
  employee = User.find_or_create_by!(email: "#{first_name.downcase}.#{last_name.downcase}@example.com") do |user|
    user.first_name = first_name
    user.last_name = last_name
    user.password = "password123"
    user.password_confirmation = "password123"
    user.role = :employee
    user.department = department
    user.active = true
  end
  employees << employee
end

# Create Projects
puts "Creating projects..."
project_data = [
  { name: "Website Redesign", description: "Complete overhaul of company website", department: departments[0], deadline: 30.days.from_now },
  { name: "Mobile App v2.0", description: "Major update to the mobile application", department: departments[0], deadline: 60.days.from_now },
  { name: "Brand Guidelines", description: "Create comprehensive brand guidelines", department: departments[1], deadline: 14.days.from_now },
  { name: "Q1 Marketing Campaign", description: "Quarterly marketing initiative", department: departments[2], deadline: 45.days.from_now },
  { name: "Employee Onboarding System", description: "Improve the onboarding process", department: departments[3], deadline: 21.days.from_now },
  { name: "CRM Integration", description: "Integrate new CRM system", department: departments[4], deadline: 90.days.from_now }
]

projects = project_data.map do |data|
  Project.find_or_create_by!(name: data[:name]) do |project|
    project.description = data[:description]
    project.department = data[:department]
    project.deadline = data[:deadline]
    project.status = :active
  end
end

# Create Tasks
puts "Creating tasks..."
task_titles = [
  "Set up development environment",
  "Create database schema",
  "Design user interface mockups",
  "Implement authentication system",
  "Write API documentation",
  "Create unit tests",
  "Review code changes",
  "Deploy to staging",
  "Performance optimization",
  "Fix reported bugs",
  "Create marketing materials",
  "Update product roadmap",
  "Conduct user research",
  "Prepare presentation",
  "Update documentation"
]

projects.each do |project|
  task_titles.sample(5).each_with_index do |title, index|
    department_employees = employees.select { |e| e.department == project.department }
    assigned_user = department_employees.sample

    Task.find_or_create_by!(title: title, project: project) do |task|
      task.description = "#{title} for #{project.name}. This task involves various activities related to the project objectives."
      task.user = assigned_user
      task.status = [ :pending, :pending, :in_progress, :completed ].sample
      task.priority = [ :low, :medium, :medium, :high, :urgent ].sample
      task.estimated_hours = [ 2, 4, 8, 16, 24, 40 ].sample
      task.due_date = rand(1..30).days.from_now
    end
  end
end

# Create sample Work Sessions for recent days
puts "Creating sample work sessions..."
(employees + managers).sample(10).each do |user|
  # Create sessions for the past 5 days
  5.times do |day_offset|
    date = day_offset.days.ago.to_date
    next if rand > 0.8 # 20% chance of no work that day

    started_at = date.to_time + rand(8..10).hours
    session_duration = rand(4..9).hours

    session = WorkSession.find_or_create_by!(
      user: user,
      started_at: started_at
    ) do |ws|
      ws.ended_at = started_at + session_duration
      ws.status = :completed
      ws.total_active_seconds = (session_duration * 0.85).to_i
      ws.total_idle_seconds = (session_duration * 0.15).to_i
    end

    # Create some screenshots for this session
    screenshot_count = rand(10..30)
    screenshot_count.times do |i|
      Screenshot.find_or_create_by!(
        work_session: session,
        user: user,
        captured_at: started_at + (i * 15).minutes
      ) do |ss|
        ss.activity_level = [ :idle, :active, :active, :active ].sample
        ss.mouse_clicks = rand(0..100)
        ss.keystrokes = rand(0..500)
        ss.current_window_title = [ "VS Code", "Chrome", "Slack", "Terminal", "Figma" ].sample
        ss.current_app_name = ss.current_window_title
      end
    end

    # Create activity logs
    ActivityLog.find_or_create_by!(
      user: user,
      work_session: session,
      activity_type: :session_start,
      created_at: started_at
    )

    ActivityLog.find_or_create_by!(
      user: user,
      work_session: session,
      activity_type: :session_end,
      created_at: started_at + session_duration
    ) do |log|
      log.metadata = { session_duration: session_duration.to_i }
    end
  end
end

# Create an active session for demo purposes
puts "Creating active demo session..."
demo_employee = employees.first
unless demo_employee.working?
  session = WorkSession.create!(
    user: demo_employee,
    started_at: Time.current - 2.hours,
    status: :active
  )

  # Create recent screenshots
  8.times do |i|
    Screenshot.create!(
      work_session: session,
      user: demo_employee,
      captured_at: session.started_at + (i * 15).minutes,
      activity_level: :active,
      mouse_clicks: rand(10..50),
      keystrokes: rand(50..200),
      current_window_title: "VS Code - project.rb",
      current_app_name: "VS Code"
    )
  end
end

puts "Seeding complete!"
puts ""
puts "Demo Accounts:"
puts "=============="
puts "Admin:    admin@example.com / password123"
puts "Manager:  manager1@example.com / password123"
puts "Employee: alice.anderson@example.com / password123"
puts ""
puts "Total records created:"
puts "  - #{Department.count} departments"
puts "  - #{User.count} users"
puts "  - #{Project.count} projects"
puts "  - #{Task.count} tasks"
puts "  - #{WorkSession.count} work sessions"
puts "  - #{Screenshot.count} screenshots"
puts "  - #{ActivityLog.count} activity logs"

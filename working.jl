using LinearAlgebra
using Plots

# # Simple beam - nodes along a line
# n_nodes = 11
# nodes = [[Float64(i-1) * 0.1, 0.0] for i in 1:n_nodes]

# # L shaped beam
# nodes = [
#     [0.0, 0.0], [0.1, 0.0], [0.2, 0.0], [0.3, 0.0], [0.4, 0.0], [0.5, 0.0],  # horizontal
#     [0.5, 0.1], [0.5, 0.2], [0.5, 0.3], [0.5, 0.4], [0.5, 0.5]              # vertical
# ]
# n_nodes = length(nodes)

# Simple 2D truss (Warren truss style)
nodes = [
    [0.0, 0.0],   # 1: bottom-left
    [0.5, 0.0],   # 2: bottom-middle
    [1.0, 0.0],   # 3: bottom-right
    [0.25, 0.4],  # 4: top-left
    [0.75, 0.4]   # 5: top-right
]
n_nodes = length(nodes)
# Edge connectivity (connect consecutive nodes)
edges = [[i, i+1] for i in 1:n_nodes-1]

# Material properties
k_spring = 1e4
damping = 0.9

# Magnetic field (upward)
B_field = [2.0, 1.0]
mag_moment = 20.0

# Fixed left end
fixed_nodes = [1]

# Simulation parameters
dt = 0.001
n_steps = 1000

# Initialize
pos = copy(nodes)
vel = [zeros(2) for _ in 1:n_nodes]
force = [zeros(2) for _ in 1:n_nodes]
mass = ones(n_nodes)

# Compute forces
function compute_forces!(force, pos)
    fill!(force, zeros(2))
    
    # Spring forces
    for edge in edges
        i, j = edge
        r = pos[j] - pos[i]
        L = norm(r)
        L0 = norm(nodes[j] - nodes[i])
        F = k_spring * (L - L0) / L * r
        force[i] += F
        force[j] -= F
    end
    
    # Magnetic force on tip (last node)
    force[end] += mag_moment * B_field
    
    # Gravity
    for i in 1:n_nodes
        force[i] += [0.0, -9.81 * mass[i]]
    end
end

# Simulate
anim = @animate for step in 1:n_steps
    compute_forces!(force, pos)
    
    for i in 1:n_nodes
        if i ∉ fixed_nodes
            vel[i] += (force[i] / mass[i]) * dt
            vel[i] *= damping
            pos[i] += vel[i] * dt
        end
    end
    
    if step % 10 == 0
        p = plot(xlim=(-0.1, 1.2), ylim=(-0.3, 0.5), 
                 aspect_ratio=:equal, legend=false,
                 title="Beam Deflection (Step $step/$n_steps)")
        
        # Original beam
        x_orig = [n[1] for n in nodes]
        y_orig = [n[2] for n in nodes]
        plot!(p, x_orig, y_orig, color=:gray, linestyle=:dash, linewidth=2)
        
        # Deformed beam
        x_def = [p[1] for p in pos]
        y_def = [p[2] for p in pos]
        plot!(p, x_def, y_def, color=:blue, linewidth=3)
        scatter!(p, x_def, y_def, color=:red, markersize=4)
        
        # Fixed node
        scatter!(p, [pos[1][1]], [pos[1][2]], 
                color=:green, markersize=8, markershape=:square)
        
        # Magnetic force arrow at tip
        quiver!(p, [pos[end][1]], [pos[end][2]], 
                quiver=([B_field[1]*0.05], [B_field[2]*0.05]), 
                color=:purple, linewidth=2)
        
        p
    end
end every 10

gif(anim, "beam_deflection.gif", fps=15)
println("Animation saved as 'beam_deflection.gif'")

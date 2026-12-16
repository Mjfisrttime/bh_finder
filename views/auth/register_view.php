<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Register - BH Finder</title>
    
    <!-- Bootstrap 5 CSS -->
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.10.0/font/bootstrap-icons.css">
    
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }

        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 20px;
            background: linear-gradient(135deg, #e91e63 0%, #9c27b0 25%, #673ab7 50%, #3f51b5 75%, #2196f3 100%);
            position: relative;
            overflow: hidden;
        }

        /* ANIMATED BACKGROUND */
        .bg-animation {
            position: fixed;
            top: 0;
            left: 0;
            width: 100%;
            height: 100%;
            z-index: 0;
            overflow: hidden;
        }

        /* Horizontal Lines Pattern */
        .line-pattern {
            position: absolute;
            width: 100%;
            height: 100%;
        }

        .line-group {
            position: absolute;
            width: 200px;
            display: flex;
            flex-direction: column;
            gap: 8px;
            opacity: 0.15;
        }

        .line {
            width: 100%;
            height: 2px;
            background: rgba(255, 255, 255, 0.6);
            border-radius: 2px;
        }

        .line-group-left {
            left: 5%;
            top: 15%;
        }

        .line-group-right {
            right: 5%;
            bottom: 15%;
        }

        /* 3D Floating Spheres */
        .floating-sphere {
            position: absolute;
            border-radius: 50%;
            background: linear-gradient(135deg, rgba(33, 150, 243, 0.8) 0%, rgba(156, 39, 176, 0.8) 100%);
            box-shadow: 
                inset -25px -25px 40px rgba(0, 0, 0, 0.3),
                inset 25px 25px 40px rgba(255, 255, 255, 0.3),
                0 30px 60px rgba(0, 0, 0, 0.4);
            animation: float3d 20s infinite ease-in-out;
        }

        .sphere-1 {
            width: 180px;
            height: 180px;
            top: 8%;
            left: 15%;
            background: linear-gradient(135deg, #2196f3 0%, #00bcd4 100%);
            animation-delay: 0s;
        }

        .sphere-2 {
            width: 280px;
            height: 280px;
            top: 15%;
            left: 35%;
            background: linear-gradient(135deg, #00bcd4 0%, #9c27b0 100%);
            animation-delay: 3s;
        }

        .sphere-3 {
            width: 120px;
            height: 120px;
            top: 10%;
            right: 25%;
            background: linear-gradient(135deg, #673ab7 0%, #e91e63 100%);
            animation-delay: 6s;
        }

        .sphere-4 {
            width: 150px;
            height: 150px;
            bottom: 15%;
            left: 10%;
            background: linear-gradient(135deg, #3f51b5 0%, #9c27b0 100%);
            animation-delay: 2s;
        }

        .sphere-5 {
            width: 100px;
            height: 100px;
            bottom: 20%;
            right: 35%;
            background: linear-gradient(135deg, #e91e63 0%, #f44336 100%);
            animation-delay: 4s;
        }

        .sphere-6 {
            width: 200px;
            height: 200px;
            bottom: 10%;
            right: 15%;
            background: linear-gradient(135deg, #9c27b0 0%, #e91e63 100%);
            animation-delay: 1s;
        }

        /* Small accent spheres */
        .sphere-small {
            width: 60px;
            height: 60px;
        }

        .sphere-7 {
            top: 35%;
            left: 8%;
            animation-delay: 5s;
        }

        .sphere-8 {
            bottom: 35%;
            right: 8%;
            animation-delay: 7s;
        }

        @keyframes float3d {
            0%, 100% {
                transform: translate(0, 0) scale(1);
            }
            25% {
                transform: translate(30px, -30px) scale(1.05);
            }
            50% {
                transform: translate(-20px, 30px) scale(0.95);
            }
            75% {
                transform: translate(25px, 15px) scale(1.02);
            }
        }

        /* Blob shapes with gradient */
        .blob-shape {
            position: absolute;
            filter: blur(60px);
            opacity: 0.5;
            animation: blobMove 25s infinite ease-in-out;
        }

        .blob-1 {
            width: 400px;
            height: 400px;
            top: -100px;
            left: -100px;
            background: radial-gradient(circle, rgba(33, 150, 243, 0.6) 0%, transparent 70%);
        }

        .blob-2 {
            width: 350px;
            height: 350px;
            bottom: -80px;
            right: -80px;
            background: radial-gradient(circle, rgba(233, 30, 99, 0.6) 0%, transparent 70%);
            animation-delay: 5s;
        }

        @keyframes blobMove {
            0%, 100% {
                transform: translate(0, 0) rotate(0deg);
            }
            33% {
                transform: translate(50px, -50px) rotate(120deg);
            }
            66% {
                transform: translate(-30px, 30px) rotate(240deg);
            }
        }

        /* REGISTER CONTAINER - Glassmorphism */
        .register-container {
            background: rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(20px);
            -webkit-backdrop-filter: blur(20px);
            border: 1px solid rgba(255, 255, 255, 0.2);
            border-radius: 30px;
            box-shadow: 
                0 8px 32px rgba(0, 0, 0, 0.3),
                inset 0 1px 0 rgba(255, 255, 255, 0.3);
            padding: 50px 55px;
            max-width: 580px;
            width: 100%;
            position: relative;
            z-index: 10;
            animation: slideUp 0.6s ease-out;
            max-height: 90vh;
            overflow-y: auto;
        }

        @keyframes slideUp {
            from {
                opacity: 0;
                transform: translateY(40px);
            }
            to {
                opacity: 1;
                transform: translateY(0);
            }
        }

        /* Custom scrollbar */
        .register-container::-webkit-scrollbar {
            width: 8px;
        }

        .register-container::-webkit-scrollbar-track {
            background: rgba(255, 255, 255, 0.1);
            border-radius: 10px;
        }

        .register-container::-webkit-scrollbar-thumb {
            background: rgba(255, 255, 255, 0.3);
            border-radius: 10px;
        }

        .register-container::-webkit-scrollbar-thumb:hover {
            background: rgba(255, 255, 255, 0.5);
        }

        /* HEADER */
        .register-header {
            text-align: center;
            margin-bottom: 35px;
        }

        .register-header h2 {
            font-size: 2.8rem;
            font-weight: 700;
            color: white;
            margin-bottom: 8px;
            text-shadow: 0 2px 10px rgba(0, 0, 0, 0.3);
            letter-spacing: -1px;
        }

        .register-header p {
            color: rgba(255, 255, 255, 0.85);
            font-size: 1.05rem;
            margin: 0;
        }

        /* ALERTS */
        .alert {
            border-radius: 12px;
            border: 1px solid rgba(255, 255, 255, 0.2);
            margin-bottom: 20px;
            background: rgba(255, 255, 255, 0.15);
            backdrop-filter: blur(10px);
            color: white;
        }

        .alert-danger {
            background: rgba(244, 67, 54, 0.25);
            border-color: rgba(244, 67, 54, 0.4);
        }

        .alert ul {
            margin: 8px 0 0 0;
            padding-left: 20px;
        }

        .alert li {
            margin-bottom: 4px;
        }

        .btn-close {
            filter: brightness(0) invert(1);
        }

        /* FORM ELEMENTS */
        .form-label {
            font-weight: 500;
            color: rgba(255, 255, 255, 0.9);
            font-size: 0.95rem;
            margin-bottom: 8px;
            display: flex;
            align-items: center;
            gap: 6px;
        }

        .form-label i {
            font-size: 0.95rem;
        }

        .form-label .text-danger {
            color: #ffc107;
            font-weight: 700;
        }

        .form-control {
            background: rgba(255, 255, 255, 0.15);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255, 255, 255, 0.25);
            border-radius: 12px;
            padding: 14px 18px;
            font-size: 1rem;
            color: white;
            transition: all 0.3s;
        }

        .form-control::placeholder {
            color: rgba(255, 255, 255, 0.5);
        }

        .form-control:focus {
            background: rgba(255, 255, 255, 0.2);
            border-color: rgba(255, 255, 255, 0.5);
            box-shadow: 0 0 0 3px rgba(255, 255, 255, 0.1);
            outline: none;
            color: white;
        }

        small.text-muted {
            font-size: 0.85rem;
            color: rgba(255, 255, 255, 0.65);
            margin-top: 4px;
            display: block;
        }

        /* Password toggle */
        .password-wrapper {
            position: relative;
        }

        .password-toggle {
            position: absolute;
            right: 15px;
            top: 50%;
            transform: translateY(-50%);
            background: none;
            border: none;
            color: rgba(255, 255, 255, 0.6);
            cursor: pointer;
            padding: 5px;
            transition: color 0.2s;
        }

        .password-toggle:hover {
            color: white;
        }

        /* BUTTONS */
        .btn-register {
            background: linear-gradient(135deg, #ffc107 0%, #ff9800 100%);
            border: none;
            padding: 15px 28px;
            font-weight: 700;
            font-size: 1.1rem;
            border-radius: 14px;
            color: white;
            text-shadow: 0 1px 2px rgba(0, 0, 0, 0.2);
            transition: all 0.3s;
            box-shadow: 0 4px 15px rgba(255, 193, 7, 0.4);
            display: flex;
            align-items: center;
            justify-content: center;
            gap: 8px;
        }

        .btn-register:hover {
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(255, 193, 7, 0.5);
            background: linear-gradient(135deg, #ffca28 0%, #ffa726 100%);
            color: white;
        }

        .btn-register:active {
            transform: translateY(0);
        }

        /* LINKS */
        .login-link {
            text-align: center;
            margin-top: 25px;
            padding-top: 25px;
            border-top: 1px solid rgba(255, 255, 255, 0.2);
        }

        .login-link p {
            color: rgba(255, 255, 255, 0.9);
            font-size: 0.95rem;
            margin: 0;
        }

        .login-link a {
            color: #ffc107;
            text-decoration: none;
            font-weight: 600;
            transition: color 0.2s;
        }

        .login-link a:hover {
            color: #ffca28;
        }

        .back-link {
            display: block;
            text-align: center;
            margin-top: 15px;
            color: rgba(255, 255, 255, 0.8);
            text-decoration: none;
            font-size: 0.875rem;
            transition: color 0.2s;
        }

        .back-link:hover {
            color: white;
        }

        /* RESPONSIVE */
        @media (max-width: 768px) {
            .register-container {
                padding: 45px 40px;
                max-width: 520px;
            }

            .register-header h2 {
                font-size: 2.4rem;
            }

            .register-header p {
                font-size: 1rem;
            }

            .form-control {
                padding: 13px 16px;
                font-size: 0.95rem;
            }

            .btn-register {
                padding: 14px 24px;
                font-size: 1.05rem;
            }
        }

        @media (max-width: 576px) {
            body {
                padding: 15px;
            }

            .register-container {
                padding: 35px 28px;
                max-width: 100%;
                border-radius: 24px;
                max-height: 85vh;
            }

            .register-header h2 {
                font-size: 2rem;
            }

            .register-header p {
                font-size: 0.95rem;
            }

            .register-header {
                margin-bottom: 30px;
            }

            .form-label {
                font-size: 0.9rem;
            }

            .form-control {
                padding: 12px 15px;
                font-size: 0.9rem;
            }

            .btn-register {
                padding: 13px 20px;
                font-size: 1rem;
            }

            .floating-sphere {
                opacity: 0.6;
            }

            .sphere-1, .sphere-2, .sphere-6 {
                width: 120px;
                height: 120px;
            }

            .sphere-3, .sphere-4, .sphere-5 {
                width: 80px;
                height: 80px;
            }

            .sphere-7, .sphere-8 {
                width: 50px;
                height: 50px;
            }
        }

        @media (max-width: 400px) {
            .register-container {
                padding: 30px 24px;
            }

            .register-header h2 {
                font-size: 1.8rem;
            }

            .form-control {
                padding: 11px 14px;
                font-size: 0.875rem;
            }

            .btn-register {
                padding: 12px 18px;
                font-size: 0.95rem;
            }
        }
    </style>
</head>
<body>

<!-- ANIMATED BACKGROUND -->
<div class="bg-animation">
    <!-- Horizontal Lines -->
    <div class="line-pattern">
        <div class="line-group line-group-left">
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
        </div>
        <div class="line-group line-group-right">
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
            <div class="line"></div>
        </div>
    </div>

    <!-- Blob gradients -->
    <div class="blob-shape blob-1"></div>
    <div class="blob-shape blob-2"></div>

    <!-- 3D Floating Spheres -->
    <div class="floating-sphere sphere-1"></div>
    <div class="floating-sphere sphere-2"></div>
    <div class="floating-sphere sphere-3"></div>
    <div class="floating-sphere sphere-4"></div>
    <div class="floating-sphere sphere-5"></div>
    <div class="floating-sphere sphere-6"></div>
    <div class="floating-sphere sphere-small sphere-7"></div>
    <div class="floating-sphere sphere-small sphere-8"></div>
</div>

<div class="register-container">
    <!-- Header -->
    <div class="register-header">
        <h2>Sign Up</h2>
        <p>Create your account</p>
    </div>
    
    <!-- Display Errors -->
    <?php if (!empty($errors)): ?>
        <div class="alert alert-danger alert-dismissible fade show" role="alert">
            <strong><i class="bi bi-exclamation-triangle"></i> Registration Failed!</strong>
            <ul class="mb-0 mt-2">
                <?php foreach ($errors as $error): ?>
                    <li><?php echo htmlspecialchars($error); ?></li>
                <?php endforeach; ?>
            </ul>
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>
    
    <!-- Registration Form -->
    <form method="POST" action="" novalidate>
        
        <!-- Email -->
        <div class="mb-3">
            <label for="email" class="form-label">
                <i class="bi bi-envelope"></i> Email Address <span class="text-danger">*</span>
            </label>
            <input 
                type="email" 
                class="form-control"
                id="email"
                name="email" 
                value="<?php echo htmlspecialchars($email ?? ''); ?>"
                placeholder="your.email@example.com"
                required
                autofocus
            >
            <small class="text-muted">We'll never share your email with anyone.</small>
        </div>
        
        <!-- Full Name -->
        <div class="mb-3">
            <label for="full_name" class="form-label">
                <i class="bi bi-person"></i> Full Name <span class="text-danger">*</span>
            </label>
            <input 
                type="text" 
                class="form-control"
                id="full_name"
                name="full_name" 
                value="<?php echo htmlspecialchars($full_name ?? ''); ?>"
                placeholder="Juan Dela Cruz"
                required
            >
        </div>
        
        <!-- Phone -->
        <div class="mb-3">
            <label for="phone" class="form-label">
                <i class="bi bi-telephone"></i> Phone Number
            </label>
            <input 
                type="tel" 
                class="form-control"
                id="phone"
                name="phone" 
                value="<?php echo htmlspecialchars($phone ?? ''); ?>"
                placeholder="09123456789"
            >
            <small class="text-muted">Optional (10-11 digits)</small>
        </div>
        
        <!-- Password -->
        <div class="mb-3">
            <label for="password" class="form-label">
                <i class="bi bi-lock"></i> Password <span class="text-danger">*</span>
            </label>
            <div class="password-wrapper">
                <input 
                    type="password" 
                    class="form-control"
                    id="password"
                    name="password" 
                    placeholder="At least 6 characters"
                    minlength="6"
                    required
                >
                <button type="button" class="password-toggle" onclick="togglePassword('password', 'toggleIcon1')">
                    <i class="bi bi-eye" id="toggleIcon1"></i>
                </button>
            </div>
            <small class="text-muted">Minimum 6 characters</small>
        </div>
        
        <!-- Confirm Password -->
        <div class="mb-3">
            <label for="confirm_password" class="form-label">
                <i class="bi bi-lock-fill"></i> Confirm Password <span class="text-danger">*</span>
            </label>
            <div class="password-wrapper">
                <input 
                    type="password" 
                    class="form-control"
                    id="confirm_password"
                    name="confirm_password" 
                    placeholder="Re-enter your password"
                    minlength="6"
                    required
                >
                <button type="button" class="password-toggle" onclick="togglePassword('confirm_password', 'toggleIcon2')">
                    <i class="bi bi-eye" id="toggleIcon2"></i>
                </button>
            </div>
        </div>
        
        <!-- Submit Button -->
        <div class="d-grid gap-2 mt-4">
            <button type="submit" class="btn btn-register">
                <i class="bi bi-person-plus"></i> Create Account
            </button>
        </div>
    </form>
    
    <!-- Login Link -->
    <div class="login-link">
        <p>
            Already have an account? 
            <a href="login.php">Login here</a>
        </p>
    </div>

    <!-- Back to Home -->
    <a href="../index.php" class="back-link">
        <i class="bi bi-arrow-left"></i> Back to Home
    </a>
</div>

<!-- Bootstrap JS Bundle -->
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>

<script>
// Password toggle function
function togglePassword(inputId, iconId) {
    const passwordInput = document.getElementById(inputId);
    const toggleIcon = document.getElementById(iconId);
    
    if (passwordInput.type === 'password') {
        passwordInput.type = 'text';
        toggleIcon.classList.remove('bi-eye');
        toggleIcon.classList.add('bi-eye-slash');
    } else {
        passwordInput.type = 'password';
        toggleIcon.classList.remove('bi-eye-slash');
        toggleIcon.classList.add('bi-eye');
    }
}

// Password Match Validation
document.querySelector('form').addEventListener('submit', function(e) {
    const password = document.getElementById('password').value;
    const confirmPassword = document.getElementById('confirm_password').value;
    
    if (password !== confirmPassword) {
        e.preventDefault();
        alert('Passwords do not match!');
        document.getElementById('confirm_password').focus();
    }
});
</script>

</body>
</html>
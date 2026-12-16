<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Login - BH Finder</title>
    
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

        /* LOGIN CONTAINER - Glassmorphism */
        .login-container {
            background: rgba(255, 255, 255, 0.1);
            backdrop-filter: blur(20px);
            -webkit-backdrop-filter: blur(20px);
            border: 1px solid rgba(255, 255, 255, 0.2);
            border-radius: 30px;
            box-shadow: 
                0 8px 32px rgba(0, 0, 0, 0.3),
                inset 0 1px 0 rgba(255, 255, 255, 0.3);
            padding: 60px 55px;
            max-width: 550px;
            width: 100%;
            position: relative;
            z-index: 10;
            animation: slideUp 0.6s ease-out;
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

        /* HEADER */
        .login-header {
            text-align: center;
            margin-bottom: 45px;
        }

        .login-header h2 {
            font-size: 3rem;
            font-weight: 700;
            color: white;
            margin-bottom: 10px;
            text-shadow: 0 2px 10px rgba(0, 0, 0, 0.3);
            letter-spacing: -1px;
        }

        .login-header p {
            color: rgba(255, 255, 255, 0.85);
            font-size: 1.1rem;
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

        .alert-success {
            background: rgba(76, 175, 80, 0.25);
            border-color: rgba(76, 175, 80, 0.4);
        }

        .alert-info {
            background: rgba(33, 150, 243, 0.25);
            border-color: rgba(33, 150, 243, 0.4);
        }

        .alert-danger {
            background: rgba(244, 67, 54, 0.25);
            border-color: rgba(244, 67, 54, 0.4);
        }

        .btn-close {
            filter: brightness(0) invert(1);
        }

        /* FORM ELEMENTS */
        .form-label {
            font-weight: 500;
            color: rgba(255, 255, 255, 0.9);
            font-size: 1rem;
            margin-bottom: 10px;
            display: block;
        }

        .form-control {
            background: rgba(255, 255, 255, 0.15);
            backdrop-filter: blur(10px);
            border: 1px solid rgba(255, 255, 255, 0.25);
            border-radius: 14px;
            padding: 16px 20px;
            font-size: 1.05rem;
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

        /* Remember me checkbox */
        .form-check {
            display: flex;
            align-items: center;
            gap: 8px;
        }

        .form-check-input {
            width: 18px;
            height: 18px;
            background: rgba(255, 255, 255, 0.15);
            border: 1px solid rgba(255, 255, 255, 0.3);
            cursor: pointer;
        }

        .form-check-input:checked {
            background-color: #ffc107;
            border-color: #ffc107;
        }

        .form-check-label {
            color: rgba(255, 255, 255, 0.9);
            font-size: 0.95rem;
            cursor: pointer;
            margin: 0;
        }

        /* BUTTONS */
        .btn-login {
            background: linear-gradient(135deg, #ffc107 0%, #ff9800 100%);
            border: none;
            padding: 16px 28px;
            font-weight: 700;
            font-size: 1.15rem;
            border-radius: 14px;
            color: white;
            text-shadow: 0 1px 2px rgba(0, 0, 0, 0.2);
            transition: all 0.3s;
            box-shadow: 0 4px 15px rgba(255, 193, 7, 0.4);
        }

        .btn-login:hover {
            transform: translateY(-2px);
            box-shadow: 0 6px 20px rgba(255, 193, 7, 0.5);
            background: linear-gradient(135deg, #ffca28 0%, #ffa726 100%);
            color: white;
        }

        .btn-login:active {
            transform: translateY(0);
        }

        /* LINKS */
        .form-footer {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin-bottom: 20px;
        }

        .forgot-link {
            color: #ffc107;
            text-decoration: none;
            font-size: 0.95rem;
            font-weight: 500;
            transition: color 0.2s;
            white-space: nowrap;
        }

        .forgot-link:hover {
            color: #ffca28;
        }

        .signup-text {
            text-align: center;
            margin-top: 30px;
            color: rgba(255, 255, 255, 0.9);
            font-size: 1rem;
        }

        .signup-text a {
            color: #ffc107;
            text-decoration: none;
            font-weight: 600;
            transition: color 0.2s;
        }

        .signup-text a:hover {
            color: #ffca28;
        }

        .back-link {
            display: block;
            text-align: center;
            margin-top: 20px;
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
            .login-container {
                padding: 50px 40px;
                max-width: 500px;
            }

            .login-header h2 {
                font-size: 2.5rem;
            }

            .login-header p {
                font-size: 1rem;
            }

            .form-control {
                padding: 15px 18px;
                font-size: 1rem;
            }

            .btn-login {
                padding: 15px 24px;
                font-size: 1.05rem;
            }
        }

        @media (max-width: 576px) {
            body {
                padding: 15px;
            }

            .login-container {
                padding: 40px 30px;
                max-width: 100%;
                border-radius: 24px;
            }

            .login-header h2 {
                font-size: 2.2rem;
            }

            .login-header p {
                font-size: 0.95rem;
            }

            .login-header {
                margin-bottom: 35px;
            }

            .form-control {
                padding: 14px 16px;
                font-size: 0.95rem;
            }

            .btn-login {
                padding: 14px 20px;
                font-size: 1rem;
            }

            .form-footer {
                flex-direction: column;
                gap: 12px;
                align-items: flex-start;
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

            .signup-text {
                font-size: 0.9rem;
            }

            .forgot-link {
                font-size: 0.85rem;
            }
        }

        @media (max-width: 400px) {
            .login-container {
                padding: 35px 25px;
            }

            .login-header h2 {
                font-size: 1.9rem;
            }

            .form-control {
                padding: 13px 15px;
                font-size: 0.9rem;
            }

            .btn-login {
                padding: 13px 18px;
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

<div class="login-container">
    <!-- Header -->
    <div class="login-header">
        <h2>Login</h2>
        <p>Username or email</p>
    </div>
    
    <!-- Success Message (from registration) -->
    <?php if (!empty($success_message)): ?>
        <div class="alert alert-success alert-dismissible fade show" role="alert">
            <i class="bi bi-check-circle"></i> 
            <?php echo htmlspecialchars($success_message); ?>
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>
    
    <!-- Logout Message -->
    <?php if (!empty($logout_message)): ?>
        <div class="alert alert-info alert-dismissible fade show" role="alert">
            <i class="bi bi-info-circle"></i> 
            <?php echo htmlspecialchars($logout_message); ?>
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>
    
    <!-- Error Messages -->
    <?php if (!empty($errors)): ?>
        <div class="alert alert-danger alert-dismissible fade show" role="alert">
            <strong><i class="bi bi-exclamation-triangle"></i> Login Failed!</strong>
            <ul class="mb-0 mt-2" style="padding-left: 20px;">
                <?php foreach ($errors as $error): ?>
                    <li><?php echo htmlspecialchars($error); ?></li>
                <?php endforeach; ?>
            </ul>
            <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
        </div>
    <?php endif; ?>
    
    <!-- Login Form -->
    <form method="POST" action="" novalidate>
        
        <!-- Email -->
        <div class="mb-3">
            <label for="email" class="form-label">
                Username or email
            </label>
            <input 
                type="email" 
                class="form-control"
                id="email"
                name="email" 
                value="<?php echo htmlspecialchars($email ?? ''); ?>"
                placeholder="Enter your email"
                required
                autofocus
            >
        </div>
        
        <!-- Password -->
        <div class="mb-3">
            <label for="password" class="form-label">
                Password
            </label>
            <div class="password-wrapper">
                <input 
                    type="password" 
                    class="form-control"
                    id="password"
                    name="password" 
                    placeholder="Enter your password"
                    required
                >
                <button type="button" class="password-toggle" onclick="togglePassword()">
                    <i class="bi bi-eye" id="toggleIcon"></i>
                </button>
            </div>
        </div>
        
        <!-- Remember Me & Forgot Password -->
        <div class="form-footer">
            <div class="form-check">
                <input class="form-check-input" type="checkbox" id="remember" name="remember">
                <label class="form-check-label" for="remember">
                    Remember me
                </label>
            </div>
            <a href="#" class="forgot-link">Forgot password?</a>
        </div>
        
        <!-- Submit Button -->
        <div class="d-grid gap-2">
            <button type="submit" class="btn btn-login">
                Login
            </button>
        </div>
    </form>
    
    <!-- Sign Up Link -->
    <div class="signup-text">
        Don't have an account? <a href="register.php">Sign up</a>
    </div>
    
    <!-- Back to Home -->
    <a href="../index.php" class="back-link">
        <i class="bi bi-arrow-left"></i> Back to Home
    </a>
</div>

<!-- Bootstrap JS Bundle -->
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>

<script>
function togglePassword() {
    const passwordInput = document.getElementById('password');
    const toggleIcon = document.getElementById('toggleIcon');
    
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
</script>

</body>
</html>
<?php
/**
 * Header Template - Shared across all pages
 * Location: includes/header.php
 */
if (!isset($pageTitle)) {
    $pageTitle = "BH FINDER - Find Your Perfect Boarding House";
}
?>
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo htmlspecialchars($pageTitle); ?></title>
    <link href="https://cdnjs.cloudflare.com/ajax/libs/bootstrap/5.3.3/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <link rel="stylesheet" href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>css/main.css">
</head>

<body>

    <!-- NAVBAR -->
    <nav class="navbar navbar-expand-lg sticky-top">
        <div class="container-fluid px-3 px-md-4">
            <a class="navbar-brand" href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>index.php">
                <i class="fas fa-home"></i> BH FINDER
            </a>
            <button class="navbar-toggler bg-light" type="button" data-bs-toggle="collapse" data-bs-target="#navbarNav">
                <span class="navbar-toggler-icon"></span>
            </button>
            <div class="collapse navbar-collapse" id="navbarNav">
                <ul class="navbar-nav ms-auto">
                    <?php if (isset($isLoggedIn) && $isLoggedIn): ?>
                        <li class="nav-item">
                            <a class="nav-link" href="#">👤 <?php echo htmlspecialchars($userName ?? ''); ?></a>
                        </li>
                        <?php if (isset($userRole) && $userRole === 'owner'): ?>
                            <li class="nav-item">
                                <a class="nav-link"
                                    href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>owner/dashboard.php">Dashboard</a>
                            </li>
                        <?php elseif (isset($userRole) && $userRole === 'admin'): ?>
                            <li class="nav-item">
                                <a class="nav-link"
                                    href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>admin/dashboard.php">Admin</a>
                            </li>
                        <?php endif; ?>
                        <li class="nav-item">
                            <a class="nav-link"
                                href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>auth/logout.php">Logout</a>
                        </li>
                    <?php else: ?>
                        <li class="nav-item">
                            <a class="btn btn-auth btn-login"
                                href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>auth/login.php">Login</a>
                        </li>
                        <li class="nav-item">
                            <a class="btn btn-auth btn-register"
                                href="<?php echo isset($baseUrl) ? $baseUrl : ''; ?>auth/register.php">Register</a>
                        </li>
                    <?php endif; ?>
                </ul>
            </div>
        </div>
    </nav>
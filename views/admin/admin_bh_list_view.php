<!-- includes/admin_bh_list_view.php -->
<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><?php echo $page_title ?? 'Boarding Houses'; ?></title>

    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.10.0/font/bootstrap-icons.css">

    <style>
        :root {
            --primary: #667eea;
            --secondary: #764ba2;
            --danger: #dc3545;
            --success: #28a745;
        }

        body {
            background-color: #f8f9fa;
        }

        .navbar {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
        }

        .sidebar {
            background: white;
            min-height: 100vh;
            padding: 20px;
            box-shadow: 2px 0 5px rgba(0, 0, 0, 0.1);
        }

        .nav-link {
            color: #333;
            padding: 12px 15px;
            margin-bottom: 10px;
            border-radius: 5px;
        }

        .nav-link:hover {
            background-color: #f0f0f0;
            color: var(--primary);
        }

        .nav-link.active {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
        }

        .main-content {
            padding: 30px;
        }

        .page-header {
            background: linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%);
            color: white;
            padding: 30px;
            border-radius: 10px;
            margin-bottom: 30px;
            display: flex;
            justify-content: space-between;
            align-items: center;
        }

        .page-header h2 {
            margin: 0;
            font-weight: bold;
        }

        .add-btn {
            background: white;
            color: var(--primary);
            border: none;
            padding: 10px 20px;
            border-radius: 5px;
            font-weight: 600;
            cursor: pointer;
            transition: all 0.3s ease;
            text-decoration: none;
            display: inline-block;
        }

        .add-btn:hover {
            transform: translateY(-2px);
            box-shadow: 0 5px 15px rgba(0, 0, 0, 0.2);
            color: var(--primary);
        }

        .table-container {
            background: white;
            border-radius: 10px;
            overflow: hidden;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }

        .table {
            margin: 0;
        }

        .table thead {
            background-color: #f8f9fa;
            border-bottom: 2px solid #dee2e6;
        }

        .table thead th {
            color: #333;
            font-weight: 600;
            padding: 15px;
            border: none;
        }

        .table tbody td {
            padding: 15px;
            vertical-align: middle;
        }

        .table tbody tr {
            border-bottom: 1px solid #dee2e6;
            transition: background-color 0.3s ease;
        }

        .table tbody tr:hover {
            background-color: #f8f9fa;
        }

        .action-buttons {
            display: flex;
            gap: 5px;
        }

        .btn-view,
        .btn-edit,
        .btn-delete {
            padding: 6px 12px;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            font-size: 0.85rem;
            text-decoration: none;
            display: inline-flex;
            align-items: center;
            gap: 5px;
            transition: all 0.3s ease;
        }

        .btn-view {
            background-color: #17a2b8;
            color: white;
        }

        .btn-view:hover {
            background-color: #138496;
            color: white;
        }

        .btn-edit {
            background-color: #ffc107;
            color: #333;
        }

        .btn-edit:hover {
            background-color: #e0a800;
            color: #333;
        }

        .btn-delete {
            background-color: var(--danger);
            color: white;
        }

        .btn-delete:hover {
            background-color: #bb2d3b;
            color: white;
        }

        .badge {
            padding: 5px 10px;
            border-radius: 20px;
            font-size: 0.85rem;
        }

        .no-data {
            text-align: center;
            padding: 40px;
            color: #666;
        }
    </style>
</head>

<body>

    <!-- NAVBAR -->
    <nav class="navbar navbar-expand-lg navbar-dark">
        <div class="container-fluid">
            <span class="navbar-brand">
                <i class="bi bi-house-door-fill"></i> BH Finder
            </span>
            <div class="ms-auto">
                <a href="../auth/logout.php" class="btn btn-light btn-sm">
                    <i class="bi bi-box-arrow-right"></i> Logout
                </a>
            </div>
        </div>
    </nav>

    <div class="container-fluid">
        <div class="row">
            <!-- SIDEBAR -->
            <div class="col-md-3 col-lg-2 sidebar">
                <nav class="nav flex-column">
                    <a class="nav-link" href="dashboard.php">
                        <i class="bi bi-speedometer2"></i> Dashboard
                    </a>
                    <a class="nav-link active" href="boarding_houses.php">
                        <i class="bi bi-building"></i> Boarding Houses
                    </a>
                    <a class="nav-link" href="rooms.php">
                        <i class="bi bi-door-open"></i> Rooms
                    </a>
                </nav>
            </div>

            <!-- MAIN CONTENT -->
            <div class="col-md-9 col-lg-10 main-content">

                <!-- PAGE HEADER -->
                <div class="page-header">
                    <div>
                        <h2><i class="bi bi-building"></i> Manage Boarding Houses</h2>
                        <p class="mb-0">Total: <?php echo count($boarding_houses); ?> properties</p>
                    </div>
                    <a href="add_boarding_house.php" class="add-btn">
                        <i class="bi bi-plus-circle"></i> Add New
                    </a>
                </div>

                <!-- TABLE -->
                <div class="table-container">
                    <?php if (count($boarding_houses) > 0): ?>
                        <table class="table table-hover">
                            <thead>
                                <tr>
                                    <th>Boarding House Name</th>
                                    <th>Owner</th>
                                    <th>City</th>
                                    <th>Address</th>
                                    <th>Rooms</th>
                                    <th>Contact</th>
                                    <th>Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                <?php foreach ($boarding_houses as $bh): ?>
                                    <tr>
                                        <td><strong><?php echo htmlspecialchars($bh['name']); ?></strong></td>
                                        <td><?php echo htmlspecialchars($bh['owner_name'] ?? 'N/A'); ?></td>
                                        <td><span class="badge bg-info"><?php echo htmlspecialchars($bh['city']); ?></span></td>
                                        <td><?php echo htmlspecialchars(substr($bh['address'], 0, 30)) . '...'; ?></td>
                                        <td><span class="badge bg-secondary"><?php echo $bh['room_count']; ?> rooms</span></td>
                                        <td><?php echo htmlspecialchars($bh['contact_number'] ?? 'N/A'); ?></td>
                                        <td>
                                            <div class="action-buttons">
                                                <a href="rooms.php?bh_id=<?php echo $bh['id']; ?>" class="btn-view">
                                                    <i class="bi bi-eye"></i> View
                                                </a>
                                                <a href="edit_boarding_house.php?id=<?php echo $bh['id']; ?>" class="btn-edit">
                                                    <i class="bi bi-pencil"></i> Edit
                                                </a>
                                                <form action="delete_boarding_house.php" method="POST" style="display:inline;"
                                                    onsubmit="return confirm('Are you sure?')">
                                                    <input type="hidden" name="id" value="<?php echo $bh['id']; ?>">
                                                    <?php echo csrfField(); ?>
                                                    <button type="submit" class="btn-delete">
                                                        <i class="bi bi-trash"></i> Delete
                                                    </button>
                                                </form>
                                            </div>
                                        </td>
                                    </tr>
                                <?php endforeach; ?>
                            </tbody>
                        </table>
                    <?php else: ?>
                        <div class="no-data">
                            <i class="bi bi-inbox" style="font-size: 3rem; color: #ccc;"></i>
                            <p>No boarding houses found</p>
                            <a href="add_boarding_house.php" class="btn btn-primary">
                                <i class="bi bi-plus-circle"></i> Add First One
                            </a>
                        </div>
                    <?php endif; ?>
                </div>

            </div>
        </div>
    </div>

    <script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
</body>

</html>
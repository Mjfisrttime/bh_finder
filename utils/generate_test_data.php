<?php
require 'config/database.php';

echo "Generating training data...\n";

$data = [
    'San Miguel' => [
        ['price' => 1500, 'wifi' => 0, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2000, 'wifi' => 1, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 3000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 0],
        ['price' => 3500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 4000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 4500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 5000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
    ],
    'Tandag City' => [
        ['price' => 1200, 'wifi' => 0, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 1800, 'wifi' => 1, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2200, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2800, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 0],
        ['price' => 3200, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 3800, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
    ]
];

$total = 0;
foreach ($data as $city => $records) {
    foreach ($records as $record) {
        // Insert 5 times per record to get 50+ samples
        for ($i = 0; $i < 5; $i++) {
            $stmt = $pdo->prepare(
                "INSERT INTO training_data (budget, wifi, ac, bathroom, kitchen, parking, final_price, city, logged_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())"
            );
            $stmt->execute([
                $record['price'],
                $record['wifi'],
                $record['ac'],
                $record['bathroom'],
                $record['kitchen'],
                $record['parking'],
                $record['price'],
                $city
            ]);
            $total++;
        }
    }
}

echo "✅ Generated $total training records\n";

// Verify
$stmt = $pdo->query("SELECT city, COUNT(*) as cnt FROM training_data GROUP BY city");
foreach ($stmt->fetchAll() as $row) {
    echo "   {$row['city']}: {$row['cnt']} samples\n";
}
?><?php
require 'config/database.php';

echo "Generating training data...\n";

$data = [
    'San Miguel' => [
        ['price' => 1500, 'wifi' => 0, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2000, 'wifi' => 1, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 3000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 0],
        ['price' => 3500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 4000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 4500, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 5000, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
    ],
    'Tandag City' => [
        ['price' => 1200, 'wifi' => 0, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 1800, 'wifi' => 1, 'ac' => 0, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2200, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 0, 'parking' => 0],
        ['price' => 2800, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 0],
        ['price' => 3200, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
        ['price' => 3800, 'wifi' => 1, 'ac' => 1, 'bathroom' => 1, 'kitchen' => 1, 'parking' => 1],
    ]
];

$total = 0;
foreach ($data as $city => $records) {
    foreach ($records as $record) {
        // Insert 5 times per record to get 50+ samples
        for ($i = 0; $i < 5; $i++) {
            $stmt = $pdo->prepare(
                "INSERT INTO training_data (budget, wifi, ac, bathroom, kitchen, parking, final_price, city, logged_at)
                 VALUES (?, ?, ?, ?, ?, ?, ?, ?, NOW())"
            );
            $stmt->execute([
                $record['price'],
                $record['wifi'],
                $record['ac'],
                $record['bathroom'],
                $record['kitchen'],
                $record['parking'],
                $record['price'],
                $city
            ]);
            $total++;
        }
    }
}

echo "✅ Generated $total training records\n";

// Verify
$stmt = $pdo->query("SELECT city, COUNT(*) as cnt FROM training_data GROUP BY city");
foreach ($stmt->fetchAll() as $row) {
    echo "   {$row['city']}: {$row['cnt']} samples\n";
}
?>
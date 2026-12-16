<?php
require 'config/database.php';

// Example: display all rows from the "rooms" table
try {
    $stmt = $pdo->query("SELECT * FROM rooms"); // change "rooms" to your table name
    $rows = $stmt->fetchAll();

    if (count($rows) > 0) {
        echo "<h2>Rooms Table</h2>";
        echo "<table border='1' cellpadding='5' cellspacing='0'>";
        echo "<tr>";
        // Print table headers dynamically
        foreach (array_keys($rows[0]) as $colName) {
            echo "<th>$colName</th>";
        }
        echo "</tr>";

        // Print table rows
        foreach ($rows as $row) {
            echo "<tr>";
            foreach ($row as $cell) {
                echo "<td>$cell</td>";
            }
            echo "</tr>";
        }
        echo "</table>";
    } else {
        echo "No data found in the table.";
    }
} catch (PDOException $e) {
    echo "Error: " . $e->getMessage();
}
?>

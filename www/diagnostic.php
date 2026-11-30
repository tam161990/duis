<?php
require_once('./libs/init.inc');

echo "<h1>DUIS Login Diagnostic</h1>";
echo "<p>PHP Version: " . PHP_VERSION . "</p>";
echo "<p>Session Status: " . (session_status() === PHP_SESSION_ACTIVE ? 'ACTIVE' : 'INACTIVE') . "</p>";

session::start();
echo "<p>Session ID: " . session_id() . "</p>";

echo "<h2>$_SESSION:</h2><pre>";
print_r($_SESSION);
echo "</pre>";

echo "<h2>$_COOKIE:</h2><pre>";
print_r($_COOKIE);
echo "</pre>";

if (userAuthorization::isLogin()) {
    echo "<h2 style='color:green'>USER IS LOGGED IN!</h2>";
    echo "<p>User ID: " . userAuthorization::getUserId() . "</p>";
    echo "<p>Login: " . userAuthorization::getUserLogin() . "</p>";
    echo "<p>Is Admin: " . (userAuthorization::isAdmin() ? 'YES' : 'NO') . "</p>";
} else {
    echo "<h2 style='color:red'>USER NOT LOGGED IN</h2>";
}

echo "<hr><a href='/'>Go to login page</a>";
?>

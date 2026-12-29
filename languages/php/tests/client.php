<?php

// Exercise confirmation from a non-strict caller, where PHP normally coerces scalars.
use Ipto\Network\Client;
use Ipto\Network\NetworkException;

require __DIR__ . '/../src/NetworkException.php';
require __DIR__ . '/../src/Client.php';

function check(bool $condition, string $message): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function rejects(string $type, callable $call): Throwable
{
    try {
        $call();
    } catch (Throwable $e) {
        if ($e instanceof $type) {
            return $e;
        }
        throw $e;
    }
    throw new RuntimeException("Expected $type");
}

check(PHP_OS_FAMILY !== 'Windows', 'The fake executable requires a POSIX shebang');
$root = __DIR__ . '/fake-' . bin2hex(random_bytes(8));
check(mkdir($root, 0700), 'Cannot create test directory');
$fake = $root . '/ipto-network';
try {
    $source = <<<'PHP'
    #!/usr/bin/env php
    <?php
    $args = array_slice($argv, 1);
    if ($args === ['request', 'fail']) {
        fwrite(STDERR, str_repeat('failure', 4096));
        exit(7);
    }
    if ($args === ['request', 'invalid']) {
        exit('invalid');
    }
    echo json_encode([getenv('IPTO_NETWORK_ENV'), $args]);
    PHP;
    check(file_put_contents($fake, $source) !== false && chmod($fake, 0700), 'Cannot install fake');
    check(putenv("PATH=$root:" . getenv('PATH')), 'Cannot set PATH');
    check(putenv('IPTO_NETWORK_ENV=offline'), 'Cannot set environment');
    $client = new Client();
    foreach (explode(' ', 'me profile listings requests responses drives offers orders logout') as $name) {
        check($client->$name() === ['offline', [$name]], $name);
    }
    $literal = 'a b; $(echo injected) & "quoted"';
    check($client->request($literal) === ['offline', ['request', $literal]], 'Literal argument');
    foreach ([
        ['draft', [$literal], ['draft', $literal]],
        ['submit', ['id', 't'], ['submit', 'id', '--updated-at', 't']],
        ['respond', ['id', $literal], ['respond', 'id', $literal]],
    ] as [$name, $args, $expected]) {
        check($client->$name(...$args) === ['offline', $expected], "Preview $name");
        check($client->$name(...[...$args, true]) === ['offline', [...$expected, '--confirm']], "Confirm $name");
        rejects(InvalidArgumentException::class, fn() => $client->$name(...[...$args, 'false']));
    }
    rejects(InvalidArgumentException::class, fn() => $client->draft('--confirm'));
    rejects(InvalidArgumentException::class, fn() => $client->submit('id', '--confirm'));
    rejects(InvalidArgumentException::class, fn() => $client->respond('--confirm', 'file'));
    $failure = rejects(NetworkException::class, fn() => $client->request('fail'));
    check($failure->getCode() === 7 && strlen($failure->getMessage()) < 1100, 'Bounded error');
    $invalid = rejects(NetworkException::class, fn() => $client->request('invalid'));
    check(str_contains($invalid->getMessage(), 'Invalid JSON'), 'Invalid JSON');
    echo "OK\n";
} finally {
    if (is_file($fake)) {
        unlink($fake);
    }
    rmdir($root);
}

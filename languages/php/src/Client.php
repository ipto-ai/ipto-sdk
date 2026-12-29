<?php

declare(strict_types=1);

namespace Ipto\Network;

use InvalidArgumentException;
use JsonException;

final class Client
{
    public function me(): mixed
    {
        return $this->run(['me']);
    }

    public function profile(): mixed
    {
        return $this->run(['profile']);
    }

    public function listings(): mixed
    {
        return $this->run(['listings']);
    }

    public function requests(): mixed
    {
        return $this->run(['requests']);
    }

    public function request(string $id): mixed
    {
        return $this->run(['request', self::value($id)]);
    }

    public function responses(): mixed
    {
        return $this->run(['responses']);
    }

    public function drives(): mixed
    {
        return $this->run(['drives']);
    }

    public function offers(): mixed
    {
        return $this->run(['offers']);
    }

    public function orders(): mixed
    {
        return $this->run(['orders']);
    }

    public function draft(string $file, mixed $confirm = false): mixed
    {
        return $this->run(['draft', self::value($file)], $confirm);
    }

    public function submit(string $id, string $updatedAt, mixed $confirm = false): mixed
    {
        return $this->run(['submit', self::value($id), '--updated-at', self::value($updatedAt)], $confirm);
    }

    public function respond(string $id, string $file, mixed $confirm = false): mixed
    {
        return $this->run(['respond', self::value($id), self::value($file)], $confirm);
    }

    public function logout(): mixed
    {
        return $this->run(['logout']);
    }

    private static function value(string $value): string
    {
        if ($value === '' || $value[0] === '-' || str_contains($value, "\0")) {
            throw new InvalidArgumentException('Expected a nonempty argument without NUL or a leading dash');
        }
        return $value;
    }

    private function run(array $args, mixed $confirm = false): mixed
    {
        // A bool parameter would coerce "false" to true for non-strict callers.
        if (!is_bool($confirm)) {
            throw new InvalidArgumentException('confirm must be a boolean');
        }
        if ($confirm) {
            $args[] = '--confirm';
        }

        // A separate stream keeps a full stderr pipe from blocking stdout.
        $stderr = @tmpfile();
        if (!$stderr) {
            throw new NetworkException('Cannot open the CLI error stream');
        }
        try {
            $streams = [['pipe', 'r'], ['pipe', 'w'], $stderr];
            $process = @proc_open(['ipto-network', ...$args], $streams, $pipes);
            if (!is_resource($process)) {
                throw new NetworkException('Cannot start ipto-network; check your PATH');
            }
            fclose($pipes[0]);
            $stdout = stream_get_contents($pipes[1]);
            fclose($pipes[1]);
            $status = proc_close($process);
            if ($status !== 0) {
                rewind($stderr);
                $detail = trim((string) fread($stderr, 1024));
                throw new NetworkException("ipto-network exited with $status: $detail", $status);
            }
        } finally {
            fclose($stderr);
        }

        try {
            return json_decode((string) $stdout, true, 512, JSON_THROW_ON_ERROR | JSON_BIGINT_AS_STRING);
        } catch (JsonException) {
            throw new NetworkException('Invalid JSON from ipto-network');
        }
    }
}

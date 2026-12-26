function power-mode --description 'Select automatic or performance power mode'
    if test (count $argv) -eq 0
        set argv status
    end
    bloodshell ipc call power $argv
end

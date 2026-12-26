# prints the value of every tide setting that the prompt in use actually draws
set -l items $tide_left_prompt_items $tide_right_prompt_items
for n in (set -n | string match -r '^tide_(left|right)_prompt_(separator|prefix|suffix).*|^tide_prompt_icon_connection$')
    echo $$n
end
for it in $items
    for n in (set -n | string match -r "^tide_$it"'_icon.*')
        echo $$n
    end
end

// Pure selection logic shared with the host test.
int SelectMode(int server, int choice, bool compatible, bool canOverride)
{
    if (!compatible || server < 1 || server > 2)
        return 0;
    if (canOverride && choice >= 0 && choice <= 2)
        return choice;
    return server;
}
bool AllowPractice(int timer, bool practice)
{
    return timer == 0 && practice;
}
float Height(int selected)
{
    return selected == 1 ? 0.49 : 1.5;
}

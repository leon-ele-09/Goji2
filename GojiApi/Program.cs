using GojiApi.Data;
using GojiApi.Delegate;
using GojiApi.Delegate;
using GojiApi.Endpoints;
using GojiApi.Model.Project;
using GojiApi.Model.TaskItem;
using GojiApi.Model.User;
using GojiApi.Repository;
using GojiApi.Model.Alarm;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.

builder.Services.AddControllers();
// Learn more about configuring OpenAPI at https://aka.ms/aspnet/openapi
builder.Services.AddOpenApi();

builder.Services.AddSingleton<PostgresConnectionFactory>();
builder.Services.AddScoped<IUser, UserRepository>();
builder.Services.AddScoped<IProject, ProjectRepository>();
builder.Services.AddScoped<ITaskItem, TaskItemRepository>();
builder.Services.AddScoped<IAlarm, AlarmRepository>();
builder.Services.AddScoped<IUserDelegate, UserDelegate>();
builder.Services.AddScoped<IProjectDelegate, ProjectDelegate>();
builder.Services.AddScoped<ITaskDelegate, TaskDelegate>();
builder.Services.AddScoped<IAlarmDelegate, AlarmDelegate>();

var app = builder.Build();

if (app.Configuration.GetValue("Database:RunInitializer", true))
{
    DbInitializer.Initialize(app.Services.GetRequiredService<PostgresConnectionFactory>());
}

// Configure the HTTP request pipeline.
if (app.Environment.IsDevelopment())
{
    app.MapOpenApi();
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/openapi/v1.json", "GojiApi v1");
    });
}

app.UseHttpsRedirection();

app.UseAuthorization();

//app.MapControllers();

app.MapProjectsEndpoints();
app.MapTasksEndpoints();
app.MapUsersEndpoints();
app.MapAlarmsEndpoints();

app.MapGet("/health", (PostgresConnectionFactory factory) =>
{
    try
    {
        using var connection = factory.CreateOpenConnection();
        using var command = connection.CreateCommand();
        command.CommandText = "SELECT 1;";
        command.ExecuteScalar();
        return Results.Text("services running");
    }
    catch (Exception)
    {
        return Results.Text("database unavailable", statusCode: StatusCodes.Status503ServiceUnavailable);
    }
});

app.Run();

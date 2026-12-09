using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.ComponentModel.DataAnnotations;
using System.Security.Cryptography;
using System.Text;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.IdentityModel.Tokens;
using BrushERP.DataAccess.Utility;
using Microsoft.Data.SqlClient;
using System.Text.Json;

namespace BrushERP.API.Controllers;

public sealed record LoginRequest([Required, StringLength(120)] string Username, [Required, StringLength(256)] string Password);

[ApiController]
[Route("api/auth")]
public sealed class AuthController(IConfiguration configuration, IWebHostEnvironment environment) : ControllerBase
{
    [AllowAnonymous]
    [HttpPost("login")]
    public async Task<IActionResult> Login([FromBody] LoginRequest request)
    {
        static bool SecureEquals(string left, string right)
        {
            var a = SHA256.HashData(Encoding.UTF8.GetBytes(left));
            var b = SHA256.HashData(Encoding.UTF8.GetBytes(right));
            return CryptographicOperations.FixedTimeEquals(a, b);
        }

        string username;
        string role;
        long userId;

        var passwordHash=SHA256.HashData(Encoding.Unicode.GetBytes(request.Password));
        try
        {
            await using var db=DBConnection.CreateConnection();
            await db.OpenAsync();
            await using var command=db.CreateCommand();
            command.CommandText="dbo.USP_APPUSER_AUTH";
            command.CommandType=System.Data.CommandType.StoredProcedure;
            command.Parameters.Add(new SqlParameter("@Username",System.Data.SqlDbType.NVarChar,120){Value=request.Username.Trim()});
            command.Parameters.Add(new SqlParameter("@PasswordHash",System.Data.SqlDbType.VarBinary,32){Value=passwordHash});
            command.Parameters.Add(new SqlParameter("@ResultJson",System.Data.SqlDbType.NVarChar,-1){Direction=System.Data.ParameterDirection.Output});
            command.Parameters.Add(new SqlParameter("@Message",System.Data.SqlDbType.NVarChar,4000){Direction=System.Data.ParameterDirection.Output});
            command.Parameters.Add(new SqlParameter("@IsSucceeded",System.Data.SqlDbType.Bit){Direction=System.Data.ParameterDirection.Output});
            await command.ExecuteNonQueryAsync();

            if (command.Parameters["@IsSucceeded"].Value is true)
            {
                var json=command.Parameters["@ResultJson"].Value as string;
                using var doc=JsonDocument.Parse(json??"{}");
                var root=doc.RootElement;
                userId=root.GetProperty("id").GetInt64();
                username=root.GetProperty("username").GetString()??request.Username.Trim();
                role=root.GetProperty("role").GetString()??"Worker";
            }
            else
            {
                if (environment.IsDevelopment())
                {
                    var expectedUser=configuration["DevelopmentAdmin:Username"];
                    var expectedPassword=configuration["DevelopmentAdmin:Password"];
                    if (!string.IsNullOrWhiteSpace(expectedUser)&&!string.IsNullOrWhiteSpace(expectedPassword)
                        && SecureEquals(request.Username,expectedUser)&&SecureEquals(request.Password,expectedPassword))
                    { userId=1;username=expectedUser;role="Owner"; }
                    else return Unauthorized(new { message="Invalid username or password." });
                }
                else return Unauthorized(new { message="Invalid username or password." });
            }
        }
        catch (SqlException ex)
        {
            if (!environment.IsDevelopment()) return StatusCode(503, new { message = "DB error " + ex.Number + ": " + ex.Message });
            var expectedUser=configuration["DevelopmentAdmin:Username"];
            var expectedPassword=configuration["DevelopmentAdmin:Password"];
            if (string.IsNullOrWhiteSpace(expectedUser)||string.IsNullOrWhiteSpace(expectedPassword)
                || !SecureEquals(request.Username,expectedUser)||!SecureEquals(request.Password,expectedPassword))
                return StatusCode(503,new { message="Authentication database is unavailable and development credentials are not configured." });
            userId=1;username=expectedUser;role="Owner";
        }

        var now = DateTime.UtcNow;
        var issuer = configuration["Authentication:Issuer"] ?? "BrushERP";
        var audience = configuration["Authentication:Audience"] ?? "BrushERP.Web";
        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(configuration["Authentication:SecretKey"]!));
        var claims = new[] { new Claim(ClaimTypes.NameIdentifier, userId.ToString()), new Claim(ClaimTypes.Name, username), new Claim(ClaimTypes.Role, role) };
        var token = new JwtSecurityToken(issuer, audience, claims, now, now.AddHours(8), new SigningCredentials(key, SecurityAlgorithms.HmacSha256));
        return Ok(new { token = new JwtSecurityTokenHandler().WriteToken(token), expiresAt = token.ValidTo, user = new { username, role } });
    }
}
